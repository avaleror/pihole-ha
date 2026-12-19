"""Format values the way pihole-FTL --config prints them (to compare) and takes them (to set)."""
import json


def _scalar(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    return str(v)


def ftl_format(v):
    if isinstance(v, (list, tuple)):
        return "[ " + ", ".join(_scalar(x) for x in v) + " ]" if v else "[]"
    return _scalar(v)


def ftl_arg(v):
    if isinstance(v, (list, tuple)):
        return json.dumps([_scalar(x) for x in v])
    return _scalar(v)


class FilterModule:
    def filters(self):
        return {"ftl_format": ftl_format, "ftl_arg": ftl_arg}
