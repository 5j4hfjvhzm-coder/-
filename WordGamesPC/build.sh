#!/bin/sh
# 단어 게임 exe 만들기: ./build.sh  →  dist/WordGames.exe
set -e
cd "$(dirname "$0")"
# 1) iOS 앱의 기본 단어장을 넣어 web/index.html 만들기
python3 - <<'PY'
import json, re
s = open('../WordGames/WordGames/BuiltInWords.swift', encoding='utf-8').read()
decks = []
for m in re.finditer(r'Deck\(id: "([^"]+)", name: "([^"]+)", words: make\(\[(.*?)\]\), builtIn: true\)', s, re.S):
    words = re.findall(r'\("((?:[^"\\]|\\.)*)", "((?:[^"\\]|\\.)*)", "((?:[^"\\]|\\.)*)"\)', m.group(3))
    decks.append({"id": m.group(1), "name": m.group(2), "builtIn": True,
                  "words": [{"id": f"b{i}-{w}", "w": w, "m": mm, "e": e} for i, (w, mm, e) in enumerate(words)]})
src = open('web/index.src.html', encoding='utf-8').read()
open('web/index.html', 'w', encoding='utf-8').write(src.replace('__DECKS__', json.dumps(decks, ensure_ascii=False)))
PY
# 2) exe 아이콘 (go-winres)
go run github.com/tc-hib/go-winres@v0.3.3 make --arch amd64
# 3) Windows용 빌드
mkdir -p dist
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o dist/WordGames.exe .
echo "완성: dist/WordGames.exe"
