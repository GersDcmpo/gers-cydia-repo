"""Copies packages into debs/ and writes Packages and Release for Cydia.
Usage: index.py <repo folder> <package.deb>..."""
import bz2, gzip, hashlib, os, re, shutil, subprocess, sys

repo, debs = sys.argv[1], sys.argv[2:]
folder = os.path.join(repo, 'debs')
os.makedirs(folder, exist_ok=True)


def fields(path):
    text = subprocess.check_output(['dpkg-deb', '-f', path], text=True).strip()
    return text, dict(re.findall(r'^([\w-]+): (.*)$', text, re.M))


def read(path):
    with open(path, 'rb') as f:
        return f.read()


# Check everything before changing anything.
plan = []
for deb in debs:
    text, f = fields(deb)
    name = '%s_%s_%s.deb' % (f['Package'], f['Version'], f['Architecture'])
    target = os.path.join(folder, name)
    if os.path.exists(target) and read(target) != read(deb):
        sys.exit('%s changed but is still version %s. Raise its version, or Cydia will not offer the update.'
                 % (f['Name'], f['Version']))
    plan.append((f, text, name, deb, target))

entries = []
for f, text, name, deb, target in sorted(plan, key=lambda p: p[0]['Name']):
    for old in os.listdir(folder):
        if old.startswith(f['Package'] + '_') and old != name:
            os.remove(os.path.join(folder, old))
            print('Removed old', old)
    if not os.path.exists(target):
        shutil.copyfile(deb, target)
    data = read(target)
    entries.append(text + '\nFilename: ./debs/%s\nSize: %d\nMD5sum: %s\nSHA1: %s\nSHA256: %s\n' % (
        name, len(data), hashlib.md5(data).hexdigest(), hashlib.sha1(data).hexdigest(), hashlib.sha256(data).hexdigest()))
    print('%-24s %s' % (f['Name'], f['Version']))

raw = '\n'.join(entries).encode()
files = {'Packages': raw, 'Packages.bz2': bz2.compress(raw), 'Packages.gz': gzip.compress(raw, mtime=0)}
for name, data in files.items():
    with open(os.path.join(repo, name), 'wb') as out:
        out.write(data)
release = ('Origin: Gers\nLabel: Gers iPad Apps\nSuite: stable\nVersion: 1.0\nCodename: ios\n'
           'Architectures: iphoneos-arm\nComponents: main\nDescription: Apps for the iPad mini on iOS 8\n')
for title, kind in (('MD5Sum', 'md5'), ('SHA1', 'sha1'), ('SHA256', 'sha256')):
    release += title + ':\n' + ''.join(' %s %d %s\n' % (hashlib.new(kind, d).hexdigest(), len(d), n) for n, d in files.items())
with open(os.path.join(repo, 'Release'), 'w', newline='\n') as out:
    out.write(release)
