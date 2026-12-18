#!/bin/bash

# Script to deploy this app to Google Cloud Run.
# Usage: ./deploy.sh [gcloud_user_id] [gcloud_project_id] [gcloud_region] [app_name]
# The app_name is the Cloud Run service to create or replace.

# Prerequisites:
#  - Set up a Google Cloud project (complicated, but I can't help you with it):
#      https://docs.cloud.google.com/run/docs/quickstarts/build-and-deploy/deploy-python-service
#  - Install gcloud tools with: curl https://sdk.cloud.google.com | bash

set -e  # stop if any step fails
cd "$(dirname "$0")"  # deploy this repository, whatever the current directory is

# Specify user, project, and region to match your needs rather than these defaults
user_id="${1:-your_email@gmail.com}"
project_id="${2:-your_project}"
region="${3:-australia-southeast1}"
app_name="${4:-example-app}"

gcloud auth login "$user_id" --project="$project_id"  # also saves it as the default project
gcloud config set run/region "$region"

# Grant the Cloud Run Builder role (roles/run.builder) to the Compute Engine default service account,
# <project-number>-compute@developer.gserviceaccount.com, which Cloud Build runs as.
# The role lets the build write logs, fetch the uploaded source, and push the built image.
# Newer projects create this account with no roles, so the build fails with an empty log.
project_number=$(gcloud projects describe "$project_id" --format='value(projectNumber)')
gcloud projects add-iam-policy-binding "$project_id" --condition=None --quiet \
  --member="serviceAccount:${project_number}-compute@developer.gserviceaccount.com" \
  --role=roles/run.builder >/dev/null

# Build each deploy's image into a new Artifact Registry repository, named for this app and the time.
# Once the new revision is live, delete this app's older repositories whole, to keep storage free.
# Deleting single images would leave their layers stored, but deleting a repository removes everything.
# If the deploy fails, the old revision keeps serving from its own repository, and the next deploy cleans up.
repo_prefix="${app_name}-"
image_repo="${repo_prefix}$(date -u +%Y%m%d-%H%M%S)"
gcloud artifacts repositories create "$image_repo" --location="$region" --repository-format=docker \
  --description="Cloud Run images for ${app_name}" --quiet

# Actually run the deployment, pushing the built image to the new repository
# --no-invoker-iam-check lets anyone call the service (e.g. browsers and Cloud Scheduler).
# --max-instances 1 keeps cpu usage to 1 so that usage remains free
gcloud run deploy "$app_name" --source . --image="${region}-docker.pkg.dev/${project_id}/${image_repo}/${app_name}" \
  --no-invoker-iam-check --max-instances 1 --quiet


#### Cleanup: avoids gcloud storage buildup to keep it free ####

# Delete this app's older image repositories, now that the new revision is live
for repo in $(gcloud artifacts repositories list --location="$region" --format='value(name.basename())' \
    | grep -E "^${repo_prefix}[0-9]{8}-[0-9]{6}$"); do  # the timestamp avoids matching e.g. app-test-*
  [[ $repo == "$image_repo" ]] && continue
  gcloud artifacts repositories delete "$repo" --location="$region" --quiet \
    || echo "Warning: could not delete old image repository $repo" >&2
done

# Delete uploaded source tarballs. Only the build reads them, and the service runs from the image.
# Having no tarballs to delete is not a problem, so only warn about other errors.
sources="gs://run-sources-${project_id}-${region}/services/${app_name}"
if ! errors=$(gcloud storage rm "${sources}/**" --quiet 2>&1 >/dev/null); then
  grep -q "matched no objects" <<<"$errors" \
    || echo "Warning: could not delete old source tarballs: $errors" >&2
fi
