#!/usr/bin/env python3
"""Download and verify the Ubuntu 22.04 ARM64 OCI filesystem layer."""
import hashlib, json, pathlib, sys, urllib.request
out = pathlib.Path(sys.argv[1])
base = 'https://registry-1.docker.io/v2/library/ubuntu'
with urllib.request.urlopen('https://auth.docker.io/token?service=registry.docker.io&scope=repository:library/ubuntu:pull') as r:
    token = json.load(r)['token']
accept = ', '.join(['application/vnd.oci.image.index.v1+json', 'application/vnd.docker.distribution.manifest.list.v2+json', 'application/vnd.oci.image.manifest.v1+json', 'application/vnd.docker.distribution.manifest.v2+json'])
def get(path, content_type=accept):
    req = urllib.request.Request(base + path, headers={'Authorization':'Bearer '+token, 'Accept':content_type})
    return urllib.request.urlopen(req, timeout=120)
with get('/manifests/22.04') as r: index = json.load(r)
entry = next(x for x in index['manifests'] if x.get('platform', {}).get('os') == 'linux' and x.get('platform', {}).get('architecture') == 'arm64')
with get('/manifests/' + entry['digest']) as r: manifest = json.load(r)
if len(manifest['layers']) != 1: raise SystemExit('Expected one Ubuntu layer; inspect image before continuing.')
layer = manifest['layers'][0]; digest = layer['digest'].split(':', 1)[1]
h = hashlib.sha256()
with get('/blobs/'+layer['digest'], 'application/octet-stream') as src, out.open('wb') as dst:
    while data := src.read(1024*1024): dst.write(data); h.update(data)
if h.hexdigest() != digest:
    out.unlink(missing_ok=True); raise SystemExit('Ubuntu image layer SHA-256 mismatch')
print('Verified Ubuntu ARM64 layer', digest)
