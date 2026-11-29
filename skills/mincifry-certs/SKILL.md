---
name: mincifry-certs
description: Корневые сертификаты УЦ Минцифры на NixOS — RSA (Russian Trusted Root CA) в системное хранилище и NSS для Chrome/Chromium/Firefox и ГОСТ (Минцифры России НУЦ корневой) в КриптоПро для ГОСТ-TLS в Chromium-Gost. Использовать при ERR_CERT_AUTHORITY_INVALID, «https зачёркнут», «Ошибка нарушения конфиденциальности» на gosuslugi.ru в Chromium-Gost, «self-signed certificate in certificate chain» на tochka.com, банках и госсайтах.
---

# Сертификаты Минцифры

Корней у Минцифры два, и ставятся они в разные места:

| Корень | Алгоритм | Для чего | Куда |
|---|---|---|---|
| `Russian Trusted Root CA` | RSA | обычный TLS: **tochka.com**, **online.sberbank.ru**, часть банков и госсайтов | система, NSS (Chrome/Chromium-Gost), Firefox — разделы 1–3 |
| `Минцифры России НУЦ корневой` (2025) | ГОСТ Р 34.10-2012 | **ГОСТ-TLS** в Chromium-Gost: **www.gosuslugi.ru** и другие сайты, которые отдают ГОСТ-сертификат Минцифры | хранилище КриптоПро `uRoot` — раздел 4 |

Отпечатки и источники всех файлов — в `certs/README.md`.

## Откуда брать

Официально — https://www.gosuslugi.ru/crt (корневой и выпускающий). Корень уже
лежит в `certs/russian_trusted_root_ca.pem`. **Перед установкой сверь отпечаток**
с тем, что на Госуслугах:

```bash
openssl x509 -in certs/russian_trusted_root_ca.pem -noout -subject -dates -fingerprint -sha256
# subject= C=RU, O=The Ministry of Digital Development and Communications, CN=Russian Trusted Root CA
# notAfter= Feb 27 21:04:15 2032 GMT
# SHA256 = D2:6D:2D:02:31:B7:C3:9F:92:CC:73:85:12:BA:54:10:35:19:E4:40:5D:68:B5:BD:70:3E:97:88:CA:8E:CF:31
```

Промежуточный (`Russian Trusted Sub CA`) ставить не нужно — сервер отдаёт его в цепочке.

## Куда ставить — три места

### 1. Система (curl, Python — всё, что берёт системный bundle)

```nix
# /etc/nixos/configuration.nix  (или импортировать nixos/mincifry.nix)
security.pki.certificateFiles = [ /etc/nixos/certs/russian_trusted_root_ca.pem ];
```

**Путь без кавычек.** Строка `"/etc/nixos/..."` не попадёт в сборку — на этом уже
спотыкались. Сертификат положить в `/etc/nixos/certs/` заранее.

### 2. Chrome и Chromium-Gost (NSS пользователя)

На Linux Chrome доверяет корням из `~/.pki/nssdb`:

```bash
bash scripts/add-mincifry-nss.sh          # Chrome/Chromium + все профили Firefox
```

Внутри — `certutil -A -n "Russian Trusted Root CA (Минцифры)" -t "C,," -d sql:$HOME/.pki/nssdb -i certs/russian_trusted_root_ca.pem`
(`certutil` из `pkgs.nssTools`).

### 3. Firefox

Отдельная база в каждом профиле `~/.mozilla/firefox/<profile>/cert9.db` — скрипт
обходит их сам.

## Проверка

```bash
bash scripts/doctor.sh | sed -n '/Корень Минцифры/,/Итог/p'   # RSA: система, NSS; ГОСТ: uRoot
curl -sS -o /dev/null -w '%{http_code} ssl_verify=%{ssl_verify_result}\n' https://tochka.com
#  403 ssl_verify=0   ← TLS доверен; 403 — защита Точки от ботов, это нормально
certutil -L -d sql:$HOME/.pki/nssdb | grep -i russian
```

После — полностью перезапустить Chrome.

### 4. ГОСТ-корень в КриптоПро (Chromium-Gost, ГОСТ-TLS)

Chromium-Gost предлагает сайту ГОСТ-шифры, и тогда, например, `www.gosuslugi.ru`
отдаёт **ГОСТ-сертификат** цепочки «сайт → `Минцифры России НУЦ подчиненный`
→ `Минцифры России НУЦ корневой`». ГОСТ-цепочку проверяет КриптоПро (msspi →
`libcapi20`), а не NSS, поэтому RSA-корня из разделов 1–3 тут недостаточно.

Симптом: в Chromium-Gost `www.gosuslugi.ru` — «Ошибка нарушения конфиденциальности»,
`ERR_CERT_AUTHORITY_INVALID`, а в Google Chrome тот же сайт открывается (там
обычный RSA-сертификат GlobalSign). curl тоже видит GlobalSign — это не значит,
что с Chromium-Gost всё в порядке.

```bash
bash scripts/add-mincifry-cryptopro.sh          # КриптоПро спросит подтверждение
bash scripts/add-mincifry-cryptopro.sh --yes    # подтвердить автоматически (для агента)
```

Скрипт сверяет SHA-256 обоих файлов, сохраняет список `uRoot`/`uCA` в
`~/.local/state/cryptopro-for-nixos/` и ставит корень в `uRoot`, выпускающий —
в `uCA`. Повторный запуск ничего не меняет.

**Не запускай `certmgr -inst -store uRoot` для корня, который уже стоит:** при
повторной установке certmgr сначала спрашивает «удалить существующий?», и
ответ `o` (например, `echo o |`) **удаляет** корень, а второго подтверждения на
установку уже нет. Проверяй наличие по SHA-1 (`656f78a4…04a9`) и проверяй так:
`out="$(certmgr -list -store uRoot)"; [[ ${out,,} == *656f78a4649a650e54043043b1c5eeec128704a9* ]]` —
**не** `certmgr … | grep -q` под `set -o pipefail`: grep закрывает канал раньше
времени, и проверка ложно отвечает «нет».

Как убедиться, что дело именно в ГОСТ-цепочке, без догадок:

```bash
chromium-gost --headless=new --log-net-log=/tmp/net.json --dump-dom https://www.gosuslugi.ru/ >/dev/null
# в /tmp/net.json: SSL_CERTIFICATES_RECEIVED с ГОСТ-сертификатом (OID 1.2.643.7.1.1.3.3),
# затем SSL_HANDSHAKE_ERROR net_error -202 (ERR_CERT_AUTHORITY_INVALID)
```

Проверено 29.11.2026, Chromium-Gost 150, CSP 5.0.13003: после установки корня
`www.gosuslugi.ru` открывается («Портал государственных услуг Российской
Федерации»), ошибок TLS в журнале нет.

**Проверка в фоновом режиме.** С `--headless` браузер представляется как
`HeadlessChrome`, и Госуслуги отвечают своей страницей «Ошибка… Код ошибки: №…»
уже после успешного TLS. Это защита от ботов, а не сертификат: для проверки
добавляй `--user-agent="Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/150.0.0.0 Safari/537.36"`.

## Доверять корню Минцифры только в одном браузере

Корень в хранилище доверия может подтвердить сертификат **любого** домена, не
только госсайтов. На Linux Chrome, Chromium, Chromium-Gost и Яндекс делят одну
базу `~/.pki/nssdb`, поэтому раздел 2 включает доверие сразу во всех. Если
нужно, чтобы RSA-корню доверял только отдельный профиль Chromium-Gost:

```bash
bash scripts/add-mincifry-nss.sh --nssdb ~/.local/share/chromium-gost-ru/home/.pki/nssdb
```

и запускай этот профиль с `HOME=~/.local/share/chromium-gost-ru/home` (NSS
берёт базу из `$HOME/.pki/nssdb`), оставив `XDG_CONFIG_HOME`, `XDG_DATA_HOME`,
`XDG_CACHE_HOME` и `XAUTHORITY` на настоящие пути, а `--user-data-dir` — на
отдельный каталог профиля. Обёртку `chromium-gost` в таком запуске не вызывай:
она ищет браузер от `$HOME` — запускай `chrome` напрямую с теми же переменными
(`LD_LIBRARY_PATH`, `CHROME_WRAPPER`, `CHROME_VERSION_EXTRA`).

ГОСТ-корень в `uRoot` — пользовательское хранилище КриптоПро: его видят все
программы этого пользователя, работающие через КриптоПро (ГОСТ-TLS, подпись),
но не обычный TLS в Chrome и Firefox.
