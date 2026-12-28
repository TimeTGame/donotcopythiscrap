#!/usr/bin/env python3
from __future__ import annotations

import json
from pathlib import Path
import re
import sys

import yaml

root = Path(__file__).resolve().parents[1]
required = [
    'pubspec.yaml',
    'lib/main.dart',
    'lib/generated/build_profile.g.dart',
    'lib/src/app/sharix_app.dart',
    'lib/src/orders/data/orders_repository.dart',
    'lib/src/messaging/data/xmpp_gateway.dart',
    'profiles/demo_unified.yaml',
]
missing = [item for item in required if not (root / item).exists()]
if missing:
    print('Missing files:', *missing, sep='\n- ')
    sys.exit(1)

scenarios = json.loads((root / 'tool/build_scenarios.json').read_text(encoding='utf-8'))
topologies = {scenario['topology'] for scenario in scenarios['scenarios']}
for profile in sorted((root / 'profiles').glob('*.yaml')):
    data = yaml.safe_load(profile.read_text(encoding='utf-8'))
    topology = data.get('application', {}).get('topology')
    if topology not in topologies:
        raise SystemExit(f'Invalid topology in {profile}: {topology}')
    features = data.get('features', {})
    if topology == 'customer' and features.get('provider'):
        raise SystemExit(f'Customer profile enables provider functions: {profile}')
    if topology == 'provider' and features.get('customer'):
        raise SystemExit(f'Provider profile enables customer functions: {profile}')
    if topology == 'staff' and (features.get('customer') or features.get('provider') or features.get('staff') is False):
        raise SystemExit(f'Staff profile enables customer/provider functions or disables staff: {profile}')
    for flag in ('tickets', 'staff'):
        if flag in features and not isinstance(features[flag], bool):
            raise SystemExit(f'Feature {flag} must be a boolean: {profile}')

app_store_remote_profiles = {
    'remote_demo_customer.yaml': {
        'code': 'open_customer',
        'display_name': 'SX Open Client',
        'bundle_id': 'com.sharix.open.customer',
        'push_app_code': 'open_customer',
    },
    'remote_demo_provider.yaml': {
        'code': 'open_provider',
        'display_name': 'SX Open Provider',
        'bundle_id': 'com.sharix.open.provider',
        'push_app_code': 'open_provider',
    },
    'remote_demo_unified.yaml': {
        'code': 'open_unified',
        'display_name': 'SX Open',
        'bundle_id': 'com.sharix.open.unified',
        'push_app_code': 'open_unified',
    },
}
for filename, expected in app_store_remote_profiles.items():
    profile = root / 'profiles' / filename
    data = yaml.safe_load(profile.read_text(encoding='utf-8'))
    application = data.get('application', {})
    identity = data.get('identity', {})
    xmpp = data.get('xmpp', {})
    push = data.get('push', {})
    features = data.get('features', {})
    actual = {
        'code': application.get('code'),
        'display_name': application.get('display_name'),
        'bundle_id': identity.get('ios_bundle_id'),
        'push_app_code': push.get('app_code'),
    }
    if actual != expected:
        raise SystemExit(f'Invalid App Store identity in {profile}: {actual}')
    if identity.get('android_application_id') != expected['bundle_id']:
        raise SystemExit(f'Android identity differs from App Store identity: {profile}')
    if not xmpp.get('enabled') or not push.get('enabled'):
        raise SystemExit(f'XMPP and push must be enabled in {profile}')
    if not features.get('background_location'):
        raise SystemExit(f'Background location must be enabled in {profile}')
    if not data.get('development', {}).get('remote_demo'):
        raise SystemExit(f'Server selection must be enabled in {profile}')

def _strip_strings_and_comments(source: str) -> str:
    result: list[str] = []
    i = 0
    length = len(source)
    while i < length:
        if source.startswith('//', i):
            end = source.find('\n', i)
            i = length if end < 0 else end
            result.append('\n')
            continue
        if source.startswith('/*', i):
            end = source.find('*/', i + 2)
            i = length if end < 0 else end + 2
            result.append(' ')
            continue
        raw = source[i] in {'r', 'R'} and i + 1 < length and source[i + 1] in {'\'', '"'}
        quote_index = i + 1 if raw else i
        if source[quote_index] in {'\'', '"'}:
            quote = source[quote_index]
            triple = source.startswith(quote * 3, quote_index)
            start = quote_index + (3 if triple else 1)
            j = start
            closed = False
            while j < length:
                if triple and source.startswith(quote * 3, j):
                    j += 3
                    closed = True
                    break
                if not triple and source[j] == quote:
                    j += 1
                    closed = True
                    break
                if not raw and source[j] == '\\':
                    j += 2
                else:
                    j += 1
            if not closed:
                raise ValueError('Unclosed string literal')
            result.append(' ')
            i = j
            continue
        result.append(source[i])
        i += 1
    return ''.join(result)

local_import = re.compile(r"package:sharix_mobile/([^'\"]+)")
for path in sorted(root.glob('lib/**/*.dart')):
    text = path.read_text(encoding='utf-8')
    try:
        cleaned = _strip_strings_and_comments(text)
    except ValueError as exc:
        raise SystemExit(f'{exc}: {path}') from exc
    for opening, closing in [('(', ')'), ('{', '}'), ('[', ']')]:
        if cleaned.count(opening) != cleaned.count(closing):
            raise SystemExit(f'Unbalanced {opening}{closing}: {path}')
    for match in local_import.finditer(text):
        target = root / 'lib' / match.group(1)
        if not target.exists():
            raise SystemExit(f'Broken local import in {path}: {match.group(0)}')

menu = (root / 'lib/src/app/menu_policy.dart').read_text(encoding='utf-8')
if '/order/new' not in menu or '/orders/available' not in menu:
    raise SystemExit('Unified menu does not contain both customer and provider destinations')
if re.search(r'(switch|toggle).*(role|mode)', menu, re.I):
    raise SystemExit('Role/mode switch found in unified menu policy')

print('Source structure and profiles OK')


