from ranchhand.routes import app
from ranchhand.telemetry import traced


@traced
def handler(event, context):
    return app.resolve(event, context)
