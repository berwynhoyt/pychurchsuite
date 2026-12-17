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

gcloud auth login "$user_id"
gcloud config set project "$project_id"
gcloud config set run/region "$region"
gcloud run deploy "$app_name" --source . --allow-unauthenticated --max-instances 1 --quiet
