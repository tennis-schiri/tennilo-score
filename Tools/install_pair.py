#!/usr/bin/env python3
"""One-command local developer installation. No uninstall, no data reset."""
import json, os, plistlib, subprocess, sys, tempfile, hashlib, urllib.request, shutil, time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PHONE = 'de.tennilo.score'
WATCH = PHONE + '.watchkitapp'
VERSION, BUILD = '0.4.3', '49'
WATCH_ICON = 'ScoreWatchIconV035'
WATCH_ICON_SHA256 = '72ce025e11bfc9f1c3e8ba44ab35a0f2ef90139c5decfd6c516b3d42eadf49d0'


DEMO_REV = 'b66186a7ff6cd24086ce1c185b95902f9324cc4a'
DEMO_BLOB = 'c2936177ce384ab72e784e287440ebf60d9b6912'

def valid_demo(data):
    return hashlib.sha1(f'blob {len(data)}\0'.encode() + data).hexdigest() == DEMO_BLOB

def prepare_demo():
    destination = ROOT / 'iPhone/DemoResources/index.html'
    if destination.exists() and valid_demo(destination.read_bytes()): return
    url = f'https://raw.githubusercontent.com/tennis-schiri/tennilo-score/{DEMO_REV}/prototype/index.html'
    with urllib.request.urlopen(url, timeout=30) as response:
        data = response.read(4000000)
    if not valid_demo(data): raise RuntimeError('Original-Demo stimmt nicht mit gepruefter Revision ueberein.')
    destination.parent.mkdir(parents=True, exist_ok=True)
    temporary = destination.with_suffix('.tmp')
    temporary.write_bytes(data)
    temporary.replace(destination)
    print('Original-Demo fuer Offline-Start in App eingebunden.', flush=True)

def run(*args):
    print('+', ' '.join(map(str, args)), flush=True)
    subprocess.run(list(map(str, args)), check=True, cwd=ROOT)


def device_json(directory, name, *args):
    path = directory / (name + '.json')
    path.unlink(missing_ok=True)
    run('xcrun', 'devicectl', *args, '--json-output', path)
    result = json.loads(path.read_text())
    if result.get('info', {}).get('outcome') != 'success':
        raise RuntimeError(f'DeviceCtl meldet keinen Erfolg: {name}')
    return result['result']


def candidates(devices, platform):
    found = []
    for d in devices:
        h = d.get('hardwareProperties') or {}
        p = d.get('deviceProperties') or {}
        c = d.get('connectionProperties') or {}
        if str(h.get('platform', '')).lower() != platform.lower():
            continue
        if c.get('pairingState') not in (None, 'paired'):
            continue
        if not d.get('identifier'):
            continue
        found.append({'id': d['identifier'], 'udid': h.get('udid'), 'name': p.get('name', d['identifier']), 'state': c.get('tunnelState', '?')})
    return found


def choose(devices, platform):
    options = candidates(devices, platform)
    if not options:
        raise RuntimeError(f'Kein gekoppeltes {platform}-Geraet in Device Hub gefunden. Entsperren, verbinden und in Xcode pruefen.')
    if len(options) == 1:
        return options[0]
    for i, d in enumerate(options, 1):
        print(f"{i}: {d['name']} ({d['state']})")
    choice = int(input(f'{platform}-Geraet waehlen: '))
    if not 1 <= choice <= len(options):
        raise RuntimeError('Ungueltige Geraetewahl')
    return options[choice - 1]


def bundle_info(path, bundle_id):
    with (path / 'Info.plist').open('rb') as f:
        info = plistlib.load(f)
    actual = (info.get('CFBundleIdentifier'), str(info.get('CFBundleShortVersionString')), str(info.get('CFBundleVersion')))
    if actual != (bundle_id, VERSION, BUILD):
        raise RuntimeError(f'Falscher Build {path}: {actual}')
    return info


def watch_icon_source():
    folder = ROOT / 'Watch/Assets.xcassets' / (WATCH_ICON + '.appiconset')
    catalog = json.loads((folder / 'Contents.json').read_text())
    source = folder / (WATCH_ICON + '.png')
    expected = [{'filename': source.name, 'idiom': 'universal', 'platform': 'watchos', 'size': '1024x1024'}]
    if catalog.get('images') != expected or hashlib.sha256(source.read_bytes()).hexdigest() != WATCH_ICON_SHA256:
        raise RuntimeError('Watch-Icon-Master oder Zuordnung stimmt nicht mit der freigegebenen Version ueberein.')
    if list(folder.parent.glob('*.appiconset')) != [folder]:
        raise RuntimeError('Mehr als ein Watch-Icon-Katalog vorhanden. Keine Installation.')
    return source


def icon_names(info):
    primary = (info.get('CFBundleIcons') or {}).get('CFBundlePrimaryIcon') or {}
    if not isinstance(primary, dict): primary = {}
    names = [name for name in (info.get('CFBundleIconName'), primary.get('CFBundleIconName')) if name]
    if not names or any(name != WATCH_ICON for name in names):
        raise RuntimeError(f'Watch-Icon-Zuordnung im gebauten Info.plist falsch: {names!r}. Keine Installation.')
    files = info.get('CFBundleIconFiles') or []
    nested = primary.get('CFBundleIconFiles') or []
    if not isinstance(files, list) or not isinstance(nested, list):
        raise RuntimeError('Ungueltige Icon-Dateiliste im gebauten Info.plist.')
    return [Path(name).stem for name in files + nested if isinstance(name, str)]


def compiled_icon_files(companion, declared):
    # Xcode can append resolution/device suffixes to the primary icon filenames.
    return sorted(p for p in companion.glob('*.png') if p.stem.startswith(WATCH_ICON) or any(p.stem == name or p.stem.startswith(name + '@') or p.stem.startswith(name + '~') for name in declared))


def catalog_icon_images(report):
    """Accept only named, compiled icon renditions, not a regular image set or header."""
    if not isinstance(report, list):
        raise ValueError('assetutil: expected JSON array')
    matches = []
    for item in report:
        if not isinstance(item, dict) or item.get('Name') != WATCH_ICON:
            continue
        if str(item.get('AssetType', '')).lower() != 'icon image':
            continue
        width, height = item.get('PixelWidth'), item.get('PixelHeight')
        if type(width) is int and type(height) is int and 40 <= width <= 1024 and width == height:
            matches.append(item)
    return matches


def check_watch_icon(companion, directory, info):
    source = watch_icon_source()
    car = companion / 'Assets.car'
    if not car.is_file() or car.stat().st_size == 0:
        raise RuntimeError('Watch-Asset-Katalog fehlt oder ist leer im gebauten App-Bundle.')
    declared = icon_names(info)
    evidence = directory / 'Watch-Icon-Pruefung'
    evidence.mkdir(exist_ok=True)
    shutil.copyfile(source, evidence / 'Master.png')
    (evidence / 'Assets.car.sha256.txt').write_text(hashlib.sha256(car.read_bytes()).hexdigest() + '\n')
    # WatchOS can keep the primary icon exclusively in Assets.car, regardless
    # of whether actool emits loose PNGs. Inspect the signed embedded product.
    catalog = None
    errors = []
    for tool in (['/usr/bin/xcrun', '--sdk', 'watchos', 'assetutil'], ['/usr/bin/assetutil'], ['/usr/bin/xcrun', 'assetutil']):
        try:
            result = subprocess.run([*tool, '--info', str(car)], capture_output=True, text=True, check=True)
            if result.returncode != 0:
                raise ValueError(f'Exit {result.returncode}: {result.stderr}')
            (evidence / 'watch-icon-assets.json').write_text(result.stdout)
            catalog = catalog_icon_images(json.loads(result.stdout))
            break
        except (OSError, subprocess.CalledProcessError, ValueError) as error:
            errors.append(f'{tool}: {error}')
    if errors:
        (evidence / 'assetutil-error.txt').write_text('\n'.join(errors))
    candidates = compiled_icon_files(companion, declared)
    if catalog is not None and not catalog:
        raise RuntimeError(f'Primaeres Watch-Icon {WATCH_ICON} nicht als Icon Image in Assets.car nachgewiesen. Abbruch vor Installation. Diagnose: {evidence}')
    if not candidates and not catalog:
        raise RuntimeError(f'Weder kompilierte Watch-Icon-PNGs noch ein gepruefter Icon-Eintrag in Assets.car gefunden. Abbruch vor Installation. Diagnose: {evidence}')
    small = False
    if candidates:
        for png in candidates:
            shutil.copyfile(png, evidence / png.name)
        result = subprocess.run(['/usr/bin/xcrun', 'swift', str(ROOT / 'Tools/verify_icon.swift'), str(source), *map(str, candidates)], capture_output=True, text=True)
        (evidence / 'pixel-report.json').write_text(result.stdout)
        (evidence / 'pixel-errors.txt').write_text(result.stderr)
        try:
            report = json.loads(result.stdout)
            passed = isinstance(report, list) and len(report) == len(candidates) and all(isinstance(item, dict) and item.get('matches') is True for item in report)
            small = passed and any(80 <= item.get('width', 0) <= 120 for item in report)
        except (ValueError, TypeError):
            passed = small = False
        if result.returncode != 0 or not passed or (not catalog and not small):
            raise RuntimeError(f'Watch-Icon-Pixelpruefung fehlgeschlagen. Keine Installation. Diagnose: {evidence}')
    mode = 'PNG-Pixelvergleich' if candidates else 'Assets.car-Strukturpruefung (kein Pixelvergleich moeglich)'
    summary = {'mode': mode, 'primaryIcon': WATCH_ICON, 'catalogVerified': bool(catalog), 'catalogRenditions': catalog or [], 'loosePNGs': [p.name for p in candidates], 'pixelComparisonPerformed': bool(candidates), 'launcherPixelsCompared': small, 'sourceSHA256': WATCH_ICON_SHA256}
    (evidence / 'verification-summary.json').write_text(json.dumps(summary, indent=2))
    print(f'Watch-Icon: {mode}; {len(catalog or [])} Icon-Eintraege in Assets.car. Diagnose: {evidence}', flush=True)
    if not candidates:
        print('Hinweis: Icon liegt in Assets.car. Bildinhalt und Launcher-Cache muessen auf der Watch visuell bestaetigt werden.', flush=True)
    return mode


def installed_version(result, bundle_id):
    apps = result.get('apps', [])
    for a in apps:
        if a.get('bundleIdentifier') == bundle_id or a.get('bundleID') == bundle_id:
            return str(a.get('version', a.get('shortVersion', ''))), str(a.get('bundleVersion', a.get('buildVersion', '')))
    return None


def verify(directory, device, bundle_id, name):
    actual = installed_version(device_json(directory, name, 'device', 'info', 'apps', '--device', device['id'], '--bundle-id', bundle_id), bundle_id)
    print(f'{name}: installierter Stand {actual}', flush=True)
    if actual != (VERSION, BUILD):
        raise RuntimeError(f'{name}: Version/Build nicht bestaetigt (erwartet {VERSION}/{BUILD}). Details in {directory}.')


def main():
    if sys.platform != 'darwin':
        raise RuntimeError('Dieses Installationsprogramm benoetigt macOS und Xcode.')
    # Keep JSON output and Xcode artifacts for diagnosing any partial installation.
    log_root = Path.home() / 'Library/Logs/TENNILO-Score'
    log_root.mkdir(parents=True, exist_ok=True)
    directory = Path(tempfile.mkdtemp(prefix=f'Install-{VERSION}-', dir=log_root))
    print(f'Installationsprotokoll und Build: {directory}', flush=True)
    devices = device_json(directory, 'devices', 'list', 'devices')['devices']
    phone, watch = choose(devices, 'iOS'), choose(devices, 'watchOS')
    print(f"Ziel: {phone['name']} + {watch['name']}")
    if input('Beide Apps auf diesen Geraeten aktualisieren? [J/n] ').strip().lower() not in ('', 'j', 'ja', 'y', 'yes'):
        print('Abgebrochen. Keine Installation ausgefuehrt.')
        return
    if not phone['udid']:
        raise RuntimeError('iPhone-UDID fehlt. iPhone in Xcode Device Hub verbinden.')
    # The iOS scheme builds the embedded Watch dependency in the same build.
    watch_icon_source()
    prepare_demo()
    derived = directory / 'DerivedData'
    run('xcodebuild', '-project', ROOT / 'TENNILOScoreNative.xcodeproj', '-scheme', 'TENNILOScore', '-configuration', 'Debug', '-destination', 'id=' + phone['udid'], '-derivedDataPath', derived, '-allowProvisioningUpdates', '-allowProvisioningDeviceRegistration', '-resultBundlePath', directory / 'Build.xcresult', 'build')
    app = derived / 'Build/Products/Debug-iphoneos/TENNILOScore.app'
    companion = app / 'Watch/TENNILOScoreWatch.app'
    bundle_info(app, PHONE)
    info = bundle_info(companion, WATCH)
    if info.get('WKCompanionAppBundleIdentifier') != PHONE or info.get('WKRunsIndependentlyOfCompanionApp') is not False:
        raise RuntimeError('Watch-Companion-Zuordnung ungueltig.')
    run('/usr/bin/codesign', '--verify', '--strict', companion)
    run('/usr/bin/codesign', '--verify', '--strict', app)
    (directory / "watch-info.plist").write_bytes(plistlib.dumps(info))
    print("Watch Icon Info:", {k: v for k,v in info.items() if "Icon" in k}, flush=True)
    icon_mode = check_watch_icon(companion, directory, info)
    # Install exactly the Watch product embedded in the signed iOS build.
    global installation_started
    installation_started = True
    # Direct installation is deliberate; iOS development installs may skip it.
    device_json(directory, 'install-phone', 'device', 'install', 'app', '--device', phone['id'], app)
    device_json(directory, 'install-watch', 'device', 'install', 'app', '--device', watch['id'], companion)
    verify(directory, phone, PHONE, 'iPhone')
    verify(directory, watch, WATCH, 'Watch')
    print(f'ERFOLG: Beide Geraete bestaetigen TENNILO Score {VERSION} (Build {BUILD}); Watch-Icon: {icon_mode}.', flush=True)
    print('Apps jetzt auf beiden Geraeten oeffnen. Keine App wurde geloescht.')
    print('Die Home-Ansicht der Watch kann devicectl nicht auslesen. Launcher-Icon visuell pruefen.')
    print('Falls das alte Icon erscheint: Watch einmal neu starten. Bei erneutem Fehler den Ordner Watch-Icon-Pruefung aus dem obigen Protokoll sichern. Keine App deinstallieren.')

installation_started = False

if __name__ == '__main__':
    try:
        main()
    except (Exception, KeyboardInterrupt) as e:
        status = 'Moeglicherweise ist nur ein Geraet aktualisiert.' if installation_started else 'Keine Installation auf einem der beiden Geraete gestartet.'
        print(f'\nNICHT vollstaendig bestaetigt: {e}\nKeine App wurde geloescht. {status} Protokoll oben beachten.', file=sys.stderr)
        sys.exit(1)
