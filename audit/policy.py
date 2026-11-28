"""Bloquea credenciales rastreadas y CVE críticas reportadas por Trivy."""
import json
import re
import subprocess
import sys
from pathlib import Path

SIGNATURES = {
    "clave privada": re.compile(rb"-----BEGIN (?:RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----"),
    "token GitHub": re.compile(rb"(?:gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{40,})"),
    "token AWS": re.compile(rb"(?:AKIA|ASIA)[A-Z0-9]{16}"),
    "credencial de prueba EV3": re.compile(rb"EP3_DEMO_" + rb"SECRET_[A-Za-z0-9]{12,}"),
}

def scan_repository():
    files = subprocess.check_output(["git", "ls-files", "-z"]).decode().split("\0")
    failed = False
    for name in filter(None, files):
        path = Path(name)
        if path.is_symlink() or not path.is_file():
            continue
        for label, pattern in SIGNATURES.items():
            if pattern.search(path.read_bytes()):
                print(f"Bloqueado: {name} ({label})")
                failed = True
    return failed

def scan_report(path):
    report = json.loads(Path(path).read_text(encoding="utf-8"))
    if not report.get("Results"):
        raise ValueError("El análisis Trivy no contiene resultados")
    failures = {
        vulnerability["VulnerabilityID"]
        for result in report["Results"]
        for vulnerability in (result.get("Vulnerabilities") or [])
        if vulnerability["Severity"] == "CRITICAL"
    }
    for identifier in sorted(failures):
        print(f"Bloqueado: CVE crítica {identifier}")
    return bool(failures)

if __name__ == "__main__":
    failed = scan_report(sys.argv[1]) if len(sys.argv) == 2 else scan_repository()
    if not failed:
        print("Auditoría aprobada")
    sys.exit(int(failed))
