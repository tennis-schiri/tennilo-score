import builtins, importlib.util, plistlib, tempfile, unittest
from pathlib import Path
from unittest.mock import patch

spec = importlib.util.spec_from_file_location('install_pair', Path(__file__).resolve().parent.parent/'Tools/install_pair.py')
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)

class InstallPairTests(unittest.TestCase):
    def device(self, platform, id):
        return {'identifier':id,'hardwareProperties':{'platform':platform,'udid':id+'-udid'},'deviceProperties':{'name':id},'connectionProperties':{'pairingState':'paired','tunnelState':'connected'}}
    def test_demo_pin(self):
        import hashlib
        data=b'test source'
        correct=hashlib.sha1(b'blob 11\0'+data).hexdigest()
        with patch.object(m,'DEMO_BLOB',correct):
            self.assertTrue(m.valid_demo(data))
            self.assertFalse(m.valid_demo(data+b'!'))
    def test_prepare_demo(self):
        from io import BytesIO
        import hashlib
        data=b'original test file'
        correct=hashlib.sha1(f'blob {len(data)}\0'.encode()+data).hexdigest()
        with tempfile.TemporaryDirectory() as tmp, patch.object(m,'ROOT',Path(tmp)),patch.object(m,'DEMO_BLOB',correct),patch.object(m.urllib.request,'urlopen',return_value=BytesIO(data)) as url:
            m.prepare_demo(); m.prepare_demo()
            self.assertEqual(url.call_count,1)
            self.assertEqual((Path(tmp)/'iPhone/DemoResources/index.html').read_bytes(),data)
    def fake_icon_tool(self, args, **kwargs):
        from types import SimpleNamespace
        import json
        if 'assetutil' in str(args[0]) or 'assetutil' in args:
            return SimpleNamespace(stdout=json.dumps([{'Name':m.WATCH_ICON,'AssetType':'Icon Image','PixelWidth':92,'PixelHeight':92}]),stderr='',returncode=0)
        candidates=args[4:]
        return SimpleNamespace(stdout=json.dumps([{'file':Path(f).name,'width':92,'matches':True} for f in candidates]),stderr='',returncode=0)
    def test_watch_icon_metadata(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            (folder/'Assets.car').write_bytes(b'mock')
            with self.assertRaises(RuntimeError): m.check_watch_icon(folder,folder,{'CFBundleIconName':'OldIcon'})
            with self.assertRaises(RuntimeError): m.check_watch_icon(folder,folder,{'CFBundleIconName':m.WATCH_ICON,'CFBundleIcons':{'CFBundlePrimaryIcon':{'CFBundleIconName':'OldIcon'}}})
            with patch.object(m.subprocess,'run',side_effect=self.fake_icon_tool):
                mode=m.check_watch_icon(folder,folder,{'CFBundleIconName':m.WATCH_ICON})
                self.assertIn('Assets.car',mode)
                self.assertFalse((folder/'Watch-Icon-Pruefung/pixel-report.json').exists())
                (folder/(m.WATCH_ICON+'46x46@2x.png')).write_bytes(b'mock')
                m.check_watch_icon(folder,folder,{'CFBundleIconName':m.WATCH_ICON})
                self.assertTrue((folder/'Watch-Icon-Pruefung/pixel-report.json').exists())
    def test_icon_pixels_reject_wrong_and_marketing_only(self):
        from types import SimpleNamespace
        with tempfile.TemporaryDirectory() as tmp:
            folder=Path(tmp);(folder/'Assets.car').write_bytes(b'mock');(folder/(m.WATCH_ICON+'.png')).write_bytes(b'mock')
            for report in ['[{"width":92,"matches":false}]','[{"width":1024,"matches":true}]','[]','bad JSON']:
                with patch.object(m.subprocess,'run',side_effect=lambda args,**kw: SimpleNamespace(stdout='not JSON',stderr='',returncode=0) if 'assetutil' in args or 'assetutil' in str(args[0]) else SimpleNamespace(stdout=report,stderr='',returncode=0)):
                    with self.assertRaisesRegex(RuntimeError,'Pixelpruefung fehlgeschlagen'): m.check_watch_icon(folder,folder,{'CFBundleIconName':m.WATCH_ICON})
    def test_catalog_only_rejects_non_icon_wrong_name_and_invalid_dimensions(self):
        from types import SimpleNamespace
        import json
        with tempfile.TemporaryDirectory() as tmp:
            folder=Path(tmp);(folder/'Assets.car').write_bytes(b'mock')
            good={'Name':m.WATCH_ICON,'AssetType':'Icon Image','PixelWidth':92,'PixelHeight':92}
            for row in [dict(good,Name='OldIcon'),dict(good,AssetType='Image'),dict(good,PixelWidth=1),dict(good,PixelHeight=90),{'Name':m.WATCH_ICON}]:
                with patch.object(m.subprocess,'run',return_value=SimpleNamespace(stdout=json.dumps([row]),stderr='',returncode=0)):
                    with self.assertRaisesRegex(RuntimeError,'nicht als Icon Image'): m.check_watch_icon(folder,folder,{'CFBundleIconName':m.WATCH_ICON})
    def test_catalog_only_unreadable_blocks(self):
        from types import SimpleNamespace
        with tempfile.TemporaryDirectory() as tmp:
            folder=Path(tmp);(folder/'Assets.car').write_bytes(b'mock')
            with patch.object(m.subprocess,'run',return_value=SimpleNamespace(stdout='',stderr='failure',returncode=1)):
                with self.assertRaisesRegex(RuntimeError,'Weder kompilierte'): m.check_watch_icon(folder,folder,{'CFBundleIconName':m.WATCH_ICON})
    def test_car_only_installs_both(self):
        names=[x[0] for x in self.simulate(car_only=True)]
        self.assertIn('install-phone',names)
        self.assertIn('install-watch',names)
    def test_source_pinned(self):
        self.assertTrue(m.watch_icon_source().is_file())
        with patch.object(m,'WATCH_ICON_SHA256','wrong'):
            with self.assertRaisesRegex(RuntimeError,'Master'): m.watch_icon_source()
    def test_device_selection(self):
        devices=[self.device('iOS','phone'),self.device('watchOS','watch')]
        self.assertEqual(m.choose(devices,'watchOS')['id'],'watch')
        with self.assertRaises(RuntimeError): m.choose([], 'iOS')
    def test_version_readback(self):
        apps={'apps':[{'bundleIdentifier':m.WATCH,'version':m.VERSION,'bundleVersion':m.BUILD}]}
        self.assertEqual(m.installed_version(apps,m.WATCH),(m.VERSION,m.BUILD))
        self.assertIsNone(m.installed_version(apps,m.PHONE))
    def simulate(self, bad_bundle=False, bad_watch=False, bad_icon=False, car_only=False):
        calls=[]
        with tempfile.TemporaryDirectory() as tmp:
            d=Path(tmp)
            def run(*args):
                calls.append(args)
                if args[0]=='xcodebuild':
                    phone=d/'DerivedData/Build/Products/Debug-iphoneos/TENNILOScore.app'
                    watch=phone/'Watch/TENNILOScoreWatch.app'
                    watch.mkdir(parents=True)
                    (watch/'Assets.car').write_bytes(b'mock')
                    if not bad_icon and not car_only: (watch/(m.WATCH_ICON+'46x46@2x.png')).write_bytes(b'mock')
                    for p,b in [(phone,m.PHONE),(watch,m.WATCH)]:
                        with (p/'Info.plist').open('wb') as f:
                            plistlib.dump({'CFBundleIdentifier':b,'CFBundleShortVersionString':m.VERSION,'CFBundleVersion':'wrong' if bad_bundle and b==m.WATCH else m.BUILD,'WKCompanionAppBundleIdentifier':m.PHONE,'WKRunsIndependentlyOfCompanionApp':False,'CFBundleIconName':m.WATCH_ICON if b==m.WATCH else 'AppIcon'},f)
            def device_json(directory,name,*args):
                calls.append((name,*args))
                if name=='devices': return {'devices':[self.device('iOS','phone'),self.device('watchOS','watch')]}
                if name.startswith('install'): return {}
                b=m.PHONE if name=='iPhone' else m.WATCH
                return {'apps':[{'bundleIdentifier':b,'version':m.VERSION,'bundleVersion':'old' if bad_watch and name=='Watch' else m.BUILD}]}
            with patch.object(m,'prepare_demo'),patch.object(m.sys,'platform','darwin'),patch.object(m.tempfile,'mkdtemp',return_value=tmp),patch.object(m,'run',side_effect=run),patch.object(m.subprocess,'run',side_effect=(lambda args,**kw: __import__('types').SimpleNamespace(stdout='[]',stderr='',returncode=0)) if bad_icon else self.fake_icon_tool),patch.object(m.Path,'home',return_value=d),patch.object(m,'device_json',side_effect=device_json),patch.object(builtins,'input',return_value=''):
                if bad_bundle or bad_watch or bad_icon:
                    with self.assertRaises(RuntimeError): m.main()
                else: m.main()
        return calls
    def test_same_build_installed_both(self):
        calls=self.simulate()
        names=[x[0] for x in calls]
        self.assertLess(names.index('install-phone'),names.index('install-watch'))
        self.assertLess(names.index('install-watch'),names.index('Watch'))
        self.assertTrue(str(calls[names.index('install-watch')][-1]).endswith('TENNILOScore.app/Watch/TENNILOScoreWatch.app'))
    def test_mismatch_before_install(self):
        self.assertNotIn('install-phone',[x[0] for x in self.simulate(bad_bundle=True)])
    def test_missing_compiled_icon_blocks_both_installs(self):
        calls=self.simulate(bad_icon=True)
        self.assertNotIn('install-phone',[x[0] for x in calls])
        self.assertNotIn('install-watch',[x[0] for x in calls])
    def test_old_watch_not_success(self):
        self.assertIn('Watch',[x[0] for x in self.simulate(bad_watch=True)])

if __name__=='__main__': unittest.main()
