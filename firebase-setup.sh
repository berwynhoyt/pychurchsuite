#!/bin/bash

# Script to serve a Cloud Run app through Firebase Hosting, so it can have a custom domain.
# Usage: ./firebase-setup.sh [gcloud_project_id] [gcloud_region] [app_name] [site]
# [app_name] is the Cloud Run service that deploy.sh created.
# [site] makes Firebase host your app on https://<site>.web.app (defaults to your gcloud_project_id)

# Cloud Run's own domain mappings only work in a few regions, and not in e.g. australia-southeast1.
# Firebase Hosting works with any region. It forwards every request to the latest Cloud Run revision,
# so you only need to run this once, not after every deploy.

# Prerequisites:
#  - Deploy the app with deploy.sh first.
#  - Install Firebase tools with: npm install -g firebase-tools

set -e  # stop if any step fails

# Specify project, region, and app to match your needs rather than these defaults
project_id="${1:-serviceplans}"
region="${2:-australia-southeast1}"
app_name="${3:-docexport}"
site="${4:-$project_id}"

firebase login  # does nothing if already logged in

# Add Firebase to the Google Cloud project, unless it already has it
if ! firebase hosting:sites:list --project="$project_id" >/dev/null 2>&1; then
  firebase projects:addfirebase "$project_id"
fi

# Create the site, unless it already exists
if ! firebase hosting:sites:get "$site" --project="$project_id" >/dev/null 2>&1; then
  firebase hosting:sites:create "$site" --project="$project_id"
fi

# Deploy a site with no files that forwards every request to the Cloud Run service.
# Firebase requires a public directory, even an empty one.
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
mkdir "$dir/public"
cat >"$dir/firebase.json" <<EOF
{
  "hosting": {
    "site": "$site",
    "public": "public",
    "rewrites": [
      { "source": "**", "run": { "serviceId": "$app_name", "region": "$region" } }
    ]
  }
}
EOF
(cd "$dir" && firebase deploy --only hosting --project="$project_id")

echo
echo "Your app is now at https://${site}.web.app"
echo "To add a custom domain, click 'Add custom domain' here, then add the DNS records it shows at your registrar:"
echo "  https://console.firebase.google.com/project/${project_id}/hosting/sites/${site}"
