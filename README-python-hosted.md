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

**Keeping storage free:** The `deploy.sh` script deletes old builds after deploying a new one to [Google Cloud Artifact Registry](https://console.cloud.google.com/artifacts). This is because each image is about 0.2GB and free tier covers 0.5GB of total storage per billing account. So it prevents build-up so you don't need to set up an Artifact Registry cleanup policy to make google delete old images automatically.

### Making Your Own App

The repository's [`main.py`](main.py) simply runs `docexport_web`. To deploy a different app, alter the `Procfile`.

To start designing your own app, copy the [`example-app`](example-app) directory. It contains a minimal `main.py`, and `requirements.txt` that installs pychurchsuite from PyPI. Now the app will be running on the URL that the command supplies, typically: `https://[APP_NAME]-[HASH]-[REGION].a.run.app/`.

### Custom domain

To replace Cloud Run's ugly URL with a domain of your own, e.g. `docexport.yourchurch.org`, serve the app through [Firebase Hosting](https://firebase.google.com/docs/hosting/cloud-run). It is free, and forwards every request to your Cloud Run app. You only need to do this once. Later runs of `deploy.sh` are served automatically.

Cloud Run's own domain mappings are simpler, but they are still in preview. They also only work in [a few regions](https://docs.cloud.google.com/run/docs/mapping-custom-domains), which exclude e.g. `australia-southeast1`.

1. Install **Firebase tools** with: `npm install -g firebase-tools`
2. Run: `./firebase-setup.sh <gcloud_project_id> <gcloud_region> <app_name> [site]`. Your app will now also be served at `https://[SITE].web.app`. Give each app in the same project its own site name.
3. In the Firebase console page that the script prints, go to `Hosting and Serverless` / `Hosting` and click `View` on the new site you just made. Click `Add custom domain` and enter your domain. Add the DNS records it shows at your registrar: typically a `TXT` record to verify ownership, and an `A` record. The HTTPS certificate can take a few hours to arrive.
