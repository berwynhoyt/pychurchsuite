## Hosting your own ChurchSuite app in the cloud using Google Services

You don't have to host your own ChurchSuite web app. You can run it for free on Google Cloud Run. It can either run your ChurchSuite app as a service or you can make it run your Python script periodically to automate periodic ChurchSuite tasks. Example source for the latter is [St Giles](https://github.com/berwynhoyt/stgiles) church.

### Google Cloud Setup

You can run this for free, hosted on Google Cloud Run. It's minimal, so it will run free even after you upgrade from the free trial.

1. Test your app on your localhost, e.g. run `docexport-web` and then browse to `localhost:8080`. See [localhost setup](README.md#developing-this-package).
2. Follow instructions to [create a Google Cloud Run 'project'](https://docs.cloud.google.com/run/docs/quickstarts/build-and-deploy/deploy-python-service) (complicated interface, but I can't help you with it)
3. Install **gcloud tools** with: `curl https://sdk.cloud.google.com | bash`
4. Create a [`config.py`](config.py) for your app by copying and editing [`churchsuite/config_defaults.py`](churchsuite/config_defaults.py).
5. Run: `./deploy.sh <gcloud_user_id> <gcloud_project_id> <gcloud_region> <app_name>`

**Secrets:** If there's a risk that team members might have access to your cloud server, you should not deploy app passwords in config.py. Instead use Google Secrets Manager. It's not hard in Python, but the recipe is beyond the scope of this README.

### Keeping image storage free

After deploying an 'image' make sure you remove old images from [Google Cloud Artifact Registry](https://console.cloud.google.com/artifacts). Each image is about 0.2GB and free tier covers 0.5GB of total storage per billing account. Or you can set up an Artifact Registry cleanup policy so google deletes old images automatically.

The repository's [`main.py`](main.py) simply runs `docexport_web`. To deploy a different app, alter the `Procfile`.

To start your own app, copy the [`example-app`](example-app) directory. It contains a minimal `main.py`, and `requirements.txt` that installs pychurchsuite from PyPI. Now the app will be running on the URL that the command supplies, typically: `https://[APP_NAME]-[HASH]-[REGION].a.run.app/`.

**Custom domain:** To change Cloud Run's ugly URL, you have to have a domain of your own and map it as follows:

1. Verify domain ownership in [Google Search Console](https://search.google.com/search-console), using the same Google account as your Cloud Run project.
2. Run `gcloud run domain-mappings create --service [APP_NAME] --domain [yourdomain] --region [REGION]`. This tells you exactly which DNS record to add at your registrar: typically a `CNAME` to `ghs.googlehosted.com` for a subdomain, or `A`/`AAAA` records for an apex domain.
