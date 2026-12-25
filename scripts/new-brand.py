#!/usr/bin/env python3
import argparse, re
from pathlib import Path

def main():
    p=argparse.ArgumentParser(description="Create a luxury Magento brand manifest")
    p.add_argument("--slug", required=True)
    p.add_argument("--domain", required=True)
    p.add_argument("--name")
    p.add_argument("--primary", default="#17130F")
    p.add_argument("--accent", default="#C8A96B")
    a=p.parse_args()
    if not re.fullmatch(r"[a-z0-9-]+",a.slug): raise SystemExit("slug must be lowercase kebab-case")
    code=a.slug.replace("-","_")
    name=a.name or " ".join(x.title() for x in a.slug.split("-"))
    out=Path(__file__).resolve().parents[1]/"brands"/f"{a.slug}.yaml"
    if out.exists(): raise SystemExit(f"{out} already exists")
    out.write_text(f'''slug: {a.slug}\nwebsite_code: {code}\nstore_group_code: {code}_group\nstore_code: {code}_en_us\ndomain: {a.domain}\ndisplay_name: {name}\nlocale: en_US\ncurrency: USD\ntheme:\n  primary: "{a.primary}"\n  accent: "{a.accent}"\n  background: "#F7F3EE"\n  heading_font: "Cormorant Garamond"\n  body_font: "Inter"\n  logo_s3_key: brands/{a.slug}/logo.svg\ncatalog:\n  source: s3\n  prefix: canonical/current/\n  shared_inventory: true\n''')
    print(out)
if __name__=="__main__": main()
