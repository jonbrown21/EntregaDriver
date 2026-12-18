#!/usr/bin/env python3
"""Prepare a temporary GitHub-hosted runner keychain. Never print credentials."""
import argparse, base64, json, os, pathlib, plistlib, secrets, subprocess
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--signing-only', action='store_true', help='Prepare signing keys without notarization credentials for a testing release')
args = parser.parse_args()
if os.environ.get('GITHUB_ACTIONS') != 'true' or os.environ.get('RUNNER_ENVIRONMENT') != 'github-hosted':
    raise SystemExit('Signing setup runs only on a GitHub-hosted Actions runner; no local keychain was accessed.')
required = ['SIGNING_P12_BASE64', 'SIGNING_P12_PASSWORD', 'APPLE_TEAM_ID']
if args.signing_only:
    required += ['INSTALLER_P12_BASE64']
else:
    required += ['APPLE_ID', 'APPLE_APP_SPECIFIC_PASSWORD']
if 'DRIVER_PROFILE_BASE64' in os.environ:
    required += ['DRIVER_PROFILE_BASE64', 'MANAGER_PROFILE_BASE64', 'INSTALLER_P12_BASE64']
missing = [name for name in required if not os.environ.get(name, '').strip()]
if missing:
    raise SystemExit('Missing GitHub release settings: ' + ', '.join(missing))
root = pathlib.Path(os.environ['RUNNER_TEMP']) / 'release-signing'
root.mkdir(mode=0o700, exist_ok=True)
def run(*args):
    result = subprocess.run(list(args), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    if result.returncode:
        # CalledProcessError includes argv, which can contain credentials.
        raise SystemExit(f'{args[0]} {args[1]} failed (exit {result.returncode}); credentials were not logged.')
def write(name, content):
    p = root / name
    fd = os.open(p, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, 'wb') as f: f.write(content)
    return p
# Validate Apple capabilities before creating a keychain or importing signing keys.
import sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / 'Installer'))
from distribution_profile import validate_profile
validated_profiles = {}
for env, keyname, bundle_id, driver in [
    ('DRIVER_PROFILE_BASE64', 'driver_profile', 'org.quicktakelab.entrega.serial', True),
    ('MANAGER_PROFILE_BASE64', 'manager_profile', 'org.jonbrown.entrega.manager', False),
]:
    if os.environ.get(env):
        try:
            content = base64.b64decode(os.environ[env], validate=True)
            decoded = subprocess.run(['openssl', 'cms', '-verify', '-inform', 'DER', '-noverify'],
                                     input=content, capture_output=True)
            if decoded.returncode:
                raise ValueError('cannot decode the Apple provisioning profile')
            data = plistlib.loads(decoded.stdout)
            validate_profile(data, bundle_id, os.environ['APPLE_TEAM_ID'], driver=driver)
            validated_profiles[keyname] = (content, data)
        except Exception as error:
            raise SystemExit(f'{env}: {error}') from None
password = secrets.token_urlsafe(40)
keychain = root / 'release.keychain-db'
run('security','create-keychain','-p',password,str(keychain))
run('security','unlock-keychain','-p',password,str(keychain))
run('security','set-keychain-settings','-lut','21600',str(keychain))
certificates = write('certificates.p12',base64.b64decode(os.environ['SIGNING_P12_BASE64'],validate=True))
run('security','import',str(certificates),'-k',str(keychain),'-P',os.environ['SIGNING_P12_PASSWORD'],'-T','/usr/bin/codesign','-T','/usr/bin/pkgbuild','-T','/usr/bin/productsign')
if os.environ.get('INSTALLER_P12_BASE64'):
    installer = write('installer.p12', base64.b64decode(os.environ['INSTALLER_P12_BASE64'], validate=True))
    run('security','import',str(installer),'-k',str(keychain),'-P',os.environ['SIGNING_P12_PASSWORD'],'-T','/usr/bin/pkgbuild','-T','/usr/bin/productsign')
run('security','set-key-partition-list','-S','apple-tool:,apple:,codesign:','-s','-k',password,str(keychain))
# Only ephemeral GitHub-hosted runners call this script.
run('security','list-keychains','-d','user','-s',str(keychain))
if not args.signing_only:
    run('xcrun','notarytool','store-credentials','release-notary',
        '--apple-id',os.environ['APPLE_ID'],
        '--team-id',os.environ['APPLE_TEAM_ID'],
        '--password',os.environ['APPLE_APP_SPECIFIC_PASSWORD'],
        '--keychain',str(keychain))
config={'keychain':str(keychain)}
for keyname, (content, data) in validated_profiles.items():
    profile = write(keyname + '.provisionprofile', content)
    config[keyname] = data['UUID']
    folder = pathlib.Path.home() / 'Library/Developer/Xcode/UserData/Provisioning Profiles'
    folder.mkdir(parents=True, exist_ok=True)
    (folder / (data['UUID'] + '.provisionprofile')).write_bytes(content)
(root/'config.json').write_text(json.dumps(config))
print('Temporary signing keychain prepared.' if args.signing_only else 'Temporary signing keychain and notarization credentials prepared.')
