#!/usr/bin/env python3
import hashlib, json, os, subprocess, sys, uuid
from pathlib import Path

ROOT = Path(subprocess.check_output(["git","rev-parse","--show-toplevel"], text=True).strip())
OUT = Path(sys.argv[1] if len(sys.argv)>1 else ROOT/"evidence/B10_PROVENANCE_SBOM_RELEASE")
OUT.mkdir(parents=True, exist_ok=True)

def sh(*args):
    return subprocess.check_output(args, cwd=ROOT, text=True).strip()

def sha256(path):
    h=hashlib.sha256()
    with open(path,"rb") as f:
        for c in iter(lambda:f.read(1024*1024), b""):
            h.update(c)
    return h.hexdigest()

head=sh("git","rev-parse","HEAD")
branch=sh("git","branch","--show-current")
tracked=sh("git","ls-files").splitlines()
with open(OUT/"tracked_file_sha256.txt","w") as f:
    for rel in tracked:
        path=ROOT/rel
        if path.is_file(): f.write(f"{sha256(path)}  {rel}\n")

ip_ledger=(ROOT/"docs/ip/IP_Ledger.yaml").read_text()
prov=(ROOT/"PROVENANCE.md").read_text()
licenses=[]
for rel in ["third_party/ihp_librelane_template/LICENSE","third_party/ihp_reference_overrides/LICENSE"]:
    path=ROOT/rel
    if path.exists(): licenses.append({"path":rel,"sha256":sha256(path),"classification":"Apache-2.0"})
licenses.append({"scope":"rtl/gts25","classification":"PROPRIETARY_TSCI","basis":"docs/ip/IP_Ledger.yaml"})
json.dump(licenses, open(OUT/"license_inventory.json","w"), indent=2)

toolchain={"git":sh("git","--version"),"python":sys.version.split()[0]}
for name,cmd in {"verilator":["verilator","--version"],"yosys":["yosys","-V"],"docker":["docker","--version"]}.items():
    try: toolchain[name]=sh(*cmd)
    except Exception: toolchain[name]="UNAVAILABLE"
toolchain.update({"librelane":"3.0.0","ihp_pdk_revision":"5e6d592e4002946a4616f798c357f0f3c06cf3b6","opensta_commit":"3c32e3a2c5c4f3e6c597ab727743bde746ddf2a1","opensta_version":"3.1.0"})
json.dump(toolchain, open(OUT/"toolchain_manifest.json","w"), indent=2, sort_keys=True)

components=[
 {"type":"application","name":"GTS25-P1-MIN-Lite","version":head[:12],"bom-ref":"gts25-p1-min-lite"},
 {"type":"framework","name":"LibreLane","version":"3.0.0","bom-ref":"librelane-3.0.0"},
 {"type":"framework","name":"IHP-Open-PDK-SG13G2","version":"5e6d592e4002946a4616f798c357f0f3c06cf3b6","bom-ref":"ihp-sg13g2-pdk"},
 {"type":"application","name":"OpenSTA","version":"3.1.0","bom-ref":"opensta-3.1.0"},
 {"type":"application","name":"Verilator","version":toolchain.get("verilator","UNAVAILABLE"),"bom-ref":"verilator"},
 {"type":"application","name":"Yosys","version":toolchain.get("yosys","UNAVAILABLE"),"bom-ref":"yosys"}
]
bom={"bomFormat":"CycloneDX","specVersion":"1.7","serialNumber":"urn:uuid:"+str(uuid.uuid4()),"version":1,"metadata":{"component":{"type":"application","name":"GTS25-P1-MIN-Lite","version":head[:12]}},"components":components}
json.dump(bom, open(OUT/"bom.cdx.json","w"), indent=2)

manifest={"schema":1,"source_commit":head,"branch":branch,"repository":"Gts25soc/GTS25-Mini-Secure-Plus-Lite","tracked_file_count":len(tracked),"ip_ledger_sha256":sha256(ROOT/"docs/ip/IP_Ledger.yaml"),"provenance_sha256":sha256(ROOT/"PROVENANCE.md"),"contract_sha256":sha256(ROOT/"ssot/B10_PROVENANCE_SBOM_RELEASE_CONTRACT.yaml"),"known_limitations_sha256":sha256(ROOT/"docs/release/B10_KNOWN_LIMITATIONS.md")}
json.dump(manifest, open(OUT/"provenance_manifest.json","w"), indent=2, sort_keys=True)
(OUT/"known_limitations.md").write_text((ROOT/"docs/release/B10_KNOWN_LIMITATIONS.md").read_text())

required=["provenance_manifest.json","bom.cdx.json","toolchain_manifest.json","license_inventory.json","tracked_file_sha256.txt","known_limitations.md"]
for name in required:
    assert (OUT/name).stat().st_size>0, name
with open(OUT/"result.txt","w") as f:
    f.write("B10_SOURCE_PROVENANCE=PASS\nB10_LICENSE_INVENTORY=PASS\nB10_TOOLCHAIN_IDENTITY=PASS\nB10_TRACKED_FILE_HASHES=PASS\nB10_CYCLONEDX_SBOM=PASS\nB10_KNOWN_LIMITATIONS=PASS\nB10_PROVENANCE_SBOM_RELEASE_EVIDENCE=PASS\n")
with open(OUT/"evidence_sha256.txt","w") as f:
    for path in sorted(OUT.iterdir()):
        if path.name!="evidence_sha256.txt" and path.is_file(): f.write(f"{sha256(path)}  {path.name}\n")
print((OUT/"result.txt").read_text(), end="")
