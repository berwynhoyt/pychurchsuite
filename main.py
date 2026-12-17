""" Default entrypoint for Cloud Run, selected by Procfile """

import flask
from churchsuite.tools.docexport_web import app

@app.route('/robots.txt')
def robots():
    """ Ask bots to stay away, since every request they make wakes up the app """
    return flask.Response("User-agent: *\nDisallow: /\n", mimetype='text/plain')
