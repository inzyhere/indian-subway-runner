"""Install the pinned Godot Android sources and our plugin into the ignored build tree."""
from pathlib import Path
import argparse
import os
import re
import shutil
import zipfile

ROOT = Path(__file__).resolve().parents[1]
def install(template, project):
    android=project/'android'
    target=android/'build'
    if target.exists() and not (target/'.isr-generated').exists():
        raise RuntimeError('Android source directory already exists. Use a fresh checkout or preserve local changes first.')
    target.mkdir(parents=True,exist_ok=True)
    (target/'.isr-generated').touch()
    (android/'.gdignore').touch()
    (android/'.build_version').write_text('4.7.2.stable')
    with zipfile.ZipFile(template) as z:
        for info in z.infolist():
            if not (target/info.filename).resolve().is_relative_to(target.resolve()):
                raise ValueError('Unexpected template path')
            z.extract(info, target)
    (target/'gradlew').chmod(0o755)
    dst=target/'src/main/java/online/inzy/rail'
    dst.mkdir(parents=True,exist_ok=True)
    for f in (ROOT/'platform/android').glob('*.java'):
        shutil.copyfile(f,dst/f.name)
    script=target/'build.gradle'
    script.write_text(script.read_text().replace('dependencies {','''dependencies {
    implementation "com.google.firebase:firebase-messaging:24.1.2"
    implementation "com.android.billingclient:billing:8.3.0"''',1))
    m=target/'src/main/AndroidManifest.xml'
    data=m.read_text().replace('<application','''<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="com.android.vending.BILLING" />
    <uses-permission android:name="com.google.android.gms.permission.AD_ID" tools:node="remove" />
    <application''',1).replace('</application>','''
        <meta-data android:name="org.godotengine.plugin.v2.RailPlatform" android:value="online.inzy.rail.RailPlatform" />
        <meta-data android:name="firebase_messaging_auto_init_enabled" android:value="false" />
        <meta-data android:name="firebase_analytics_collection_enabled" android:value="false" />
        <meta-data android:name="firebase_data_collection_default_enabled" android:value="false" />
        <receiver android:name="online.inzy.rail.RailReminder" android:exported="false" />
        <service android:name="online.inzy.rail.RailMessaging" android:exported="false">
            <intent-filter><action android:name="com.google.firebase.MESSAGING_EVENT" /></intent-filter>
        </service>
    </application>''')
    m.write_text(data)
    values={'google_app_id':'FCM_APP_ID','gcm_defaultSenderId':'FCM_SENDER_ID',
            'project_id':'FCM_PROJECT_ID','google_api_key':'FCM_ANDROID_API_KEY'}
    res=target/'res/values/rail_firebase.xml'
    if any(os.getenv(k) for k in values.values()):
        lines=['<resources>']
        for field,k in values.items():
            value=os.getenv(k,'')
            if not re.fullmatch('[A-Za-z0-9_:.\\-]+',value):
                raise ValueError(f'Missing or invalid Android client configuration {k}')
            lines.append(f'<string name="{field}" translatable="false">{value}</string>')
        res.write_text('\n'.join(lines+['</resources>']))
    elif res.exists():res.unlink()
    # Keep the normal preset usable without a local Gradle/Android SDK build.
    preset=project/'export_presets.cfg'
    preset.write_text(preset.read_text().replace('gradle_build/use_gradle_build=false','gradle_build/use_gradle_build=true'))
    print('Android module prepared')

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--template',type=Path,default=Path.home()/'.local/share/godot/export_templates/4.7.2.stable/android_source.zip')
    args=parser.parse_args()
    install(args.template,ROOT/'godot')
