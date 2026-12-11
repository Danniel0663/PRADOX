"""Add the browser adapter only to the Pages build."""
from pathlib import Path
import shutil

site = Path("_site")
index = site / "index.html"
html = index.read_text(encoding="utf-8")
bootstrap = '<script src="flutter_bootstrap.js" async></script>'
if html.count(bootstrap) != 1:
    raise SystemExit("Expected one Flutter bootstrap script")
index.write_text(html.replace(bootstrap, '<script src="public-demo.js"></script>\n  ' + bootstrap),
                 encoding="utf-8")
shutil.copyfile(Path(__file__).with_name("public-demo.js"), site / "public-demo.js")
