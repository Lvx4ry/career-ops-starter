"""Offline publish audit: explicit file types, private-data patterns, local links."""
import json, re, sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
allowed_roots = {'config', 'docs', 'prompts', 'scripts', 'tests', '.github'}
allowed_files = {'.gitignore', '.gitattributes', 'README.md', 'AGENTS.md', 'LICENSE', 'THIRD_PARTY_NOTICES.md'}
allowed_suffixes = {'.md', '.txt', '.ps1', '.js', '.sh', '.env', '.json', '.yml', '.yaml', '.py'}
patterns = {
    'user-specific Windows path': r'(?i)[a-z]:[\\/]+users[\\/]+(?!public\b)[a-z0-9_-]+',
    'private key': r'-----BEGIN (?:OPENSSH |RSA |EC )?PRIVATE KEY-----',
    'access token': r'\b(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{30,}|sk-[A-Za-z0-9]{30,})\b',
    'personal Drive ID': r'(?:drive\.google\.com/(?:file/d/|drive/folders/))[A-Za-z0-9_-]{15,}',
    'connector account ID': r'\blink_[a-z0-9]{20,}\b',
}
errors = []
count = 0
for path in root.rglob('*'):
    rel = path.relative_to(root)
    if any(part in {'.git', '__pycache__'} for part in rel.parts) or not path.is_file():
        continue
    count += 1
    if (len(rel.parts)==1 and rel.name not in allowed_files) or (len(rel.parts)>1 and rel.parts[0] not in allowed_roots):
        errors.append(f'{rel}: not in publication allowlist')
    if path.name not in allowed_files and path.suffix not in allowed_suffixes:
        errors.append(f'{rel}: unexpected file type')
    try:
        text = path.read_text(encoding='utf-8-sig')
    except UnicodeError:
        errors.append(f'{rel}: binary or non-UTF8 content'); continue
    for label, pattern in patterns.items():
        if re.search(pattern, text): errors.append(f'{rel}: {label}')
    for email in re.findall(r'[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}', text):
        if not re.search(r'@(?:[^@.]+\.)?example\.(?:com|org|net)$', email):
            errors.append(f'{rel}: non-example email address')
    if path.suffix=='.json':
        try: json.loads(text)
        except ValueError: errors.append(f'{rel}: invalid JSON')
    if path.suffix in {'.sh','.env','.yaml','.py'} and b'\r\n' in path.read_bytes(): errors.append(f'{rel}: CRLF in Linux input')
    if path.suffix=='.md':
        for link in re.findall(r'\[[^\]]+\]\(([^)]+)\)',text):
            if '://' in link or link.startswith('#'): continue
            target=link.split('#')[0]
            if target and not (path.parent/target).exists(): errors.append(f'{rel}: missing local link {target}')
cfg=json.loads((root/'config/config.example.json').read_text())
if cfg.get('getonbrd_mcp') is not False: errors.append('MCP must be opt-in')
if cfg['mail']['authorized'] or cfg['backup']['authorized']: errors.append('Example must default to unauthorized external writes')
if cfg['mail']['sender'] or cfg['mail']['recipient'] or cfg['backup']['folder_id']: errors.append('Example must have empty account destinations')
lock=json.loads((root/'config/upstream-package-lock.json').read_text())
if lock.get('name')!='career-ops' or lock.get('version')!='1.40.0': errors.append('Unexpected upstream dependency lock')
if errors:
    print('\n'.join(errors));sys.exit(1)
print(f'PASS: {count} publication files; JSON, local links, defaults and private-data patterns checked.')
