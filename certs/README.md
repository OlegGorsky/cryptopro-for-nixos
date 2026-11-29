# Сертификаты УЦ Минцифры

Перед установкой сверяй отпечаток. Корни могут перевыпустить — тогда обнови
файл и отпечаток здесь и в скриптах.

| Файл | Что это | Где нужен | Действует до | SHA-256 |
|---|---|---|---|---|
| `russian_trusted_root_ca.pem` | `Russian Trusted Root CA` — корень RSA | обычный TLS: Chrome, Chromium-Gost, Firefox, curl (Точка, Сбер и др.) | 27.02.2032 | `D2:6D:2D:02:31:B7:C3:9F:92:CC:73:85:12:BA:54:10:35:19:E4:40:5D:68:B5:BD:70:3E:97:88:CA:8E:CF:31` |
| `mincifry_gost2025_root.pem` | `Минцифры России НУЦ корневой` — корень **ГОСТ Р 34.10-2012** (2025) | **ГОСТ-TLS** в Chromium-Gost через КриптоПро (хранилище `uRoot`), например `www.gosuslugi.ru` | 24.05.2040 | `5B:51:DB:72:1B:7C:34:95:8E:D7:43:2A:E9:17:A9:12:97:DD:37:50:8B:2C:AE:4F:85:8F:FB:AC:6B:C5:25:EF` |
| `mincifry_gost2025_subca.pem` | `Минцифры России НУЦ подчиненный` — выпускающий ГОСТ (2025) | необязательно: сервер отдаёт его в цепочке; ставится в `uCA` для проверок без сети | 27.05.2030 | `B8:09:28:1B:F0:7B:86:5B:CD:D7:F5:74:6B:F1:EB:B7:CC:EE:09:3D:5C:63:B0:16:DD:91:EE:3B:22:CD:A8:D1` |

SHA-1 (так их показывает `certmgr -list`): RSA-корень `8ff915ccab7bc16f8c5c8099d53e0e115b3aec2f`,
ГОСТ-корень `656f78a4649a650e54043043b1c5eeec128704a9`, ГОСТ-подчинённый `59064decebc5145cc1be8465c292cbe2ef83b31d`.

## Откуда взяты

- RSA: https://gu-st.ru/content/downloads/Russian_Trusted_Root_CA.cer (страница https://www.gosuslugi.ru/crt).
- ГОСТ: адреса из поля «Доступ к сведениям ЦС» (AIA) самих сертификатов на сервере Минцифры:
  - http://nuc-cdp.digital.gov.ru/cdp/rootca_gost2025_d8485616c8db8142950c7c928bea37e711a5bdea.cer
  - http://nuc-cdp.digital.gov.ru/cdp/subca_gost2025_86cff9e065eb131a38478da511e2172b7ac025f1.cer

Проверено 29.11.2026: ГОСТ-корень с `digital.gov.ru` байт-в-байт совпал с корнем,
который присылает в цепочке `www.gosuslugi.ru`; RSA-набор подтверждает
`online.sberbank.ru` (`curl --cacert` только с ним даёт ответ сервера).

```bash
openssl x509 -in certs/mincifry_gost2025_root.pem -noout -subject -enddate -fingerprint -sha256 -nameopt utf8
```

`openssl` из nixpkgs печатает ГОСТ-сертификаты, но не проверяет ГОСТ-подписи —
цепочку ГОСТ проверяет КриптоПро.
