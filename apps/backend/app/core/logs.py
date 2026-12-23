"""Log output of the service."""

import logging

SERVICE_LOGGER = "riwi"


def configure_logging() -> None:
    """Write the `riwi.*` loggers to stderr from the `INFO` level.

    Python discards `INFO` records by default. Calling this again does not
    duplicate the output, and the loggers of other libraries are not changed.
    """
    service_logger = logging.getLogger(SERVICE_LOGGER)
    service_logger.setLevel(logging.INFO)
    if not service_logger.handlers:
        handler = logging.StreamHandler()
        handler.setFormatter(logging.Formatter("%(asctime)s %(levelname)s %(name)s %(message)s"))
        service_logger.addHandler(handler)
