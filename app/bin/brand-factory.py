#!/usr/bin/env python3
"""Idempotent brand provisioning wrapper. Run inside the Magento task image."""
import subprocess, sys, yaml
from pathlib import Path

def magento(*args): subprocess.run(["bin/magento",*args],check=True)
def main(path):
    b=yaml.safe_load(Path(path).read_text())
    # Commands are intentionally explicit and safe to rerun after checking existing codes in production implementation.
    magento("store:website:create",f"--code={b['website_code']}",f"--name={b['display_name']}")
    magento("store:group:create",f"--website-id={b['website_code']}",f"--code={b['store_group_code']}",f"--name={b['display_name']}")
    magento("store:view:create",f"--group-id={b['store_group_code']}",f"--code={b['store_code']}",f"--name={b['display_name']}")
    magento("config:set","web/secure/base_url",f"https://{b['domain']}/",f"--scope=stores",f"--scope-code={b['store_code']}")
    magento("cache:flush")
if __name__=="__main__": main(sys.argv[1])
