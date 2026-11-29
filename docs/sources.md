# Официальные источники

Сверяйся с ними, если версия или поведение отличаются от описанного здесь.

- КриптоПро CSP, загрузка (нужен вход): https://www.cryptopro.ru/products/csp/downloads
- ЭЦП Browser plug-in: https://www.cryptopro.ru/products/cades/plugin
- Страница проверки плагина: https://www.cryptopro.ru/sites/default/files/products/cades/demopage/cades_bes_sample.html
- Матрица ГОСТ-TLS по браузерам и ОС: https://cryptopro.ru/products/csp/tls
- Документация КриптоПро: https://docs.cryptopro.ru/
- Справочник CSP 5.0 R4 (cpconfig, csptest, certmgr): https://cpdn.cryptopro.ru/content/csp50r4/html/titul.html
- Удаление старого расширения из Chrome Web Store (новость КриптоПро, 02.2025):
  https://www.cryptopro.ru/news/2025/02/ob-udalenii-rasshireniya-dlya-cryptopro-etsp-browser-plug-iz-magazina-prilozhenii-googl
- Chromium-Gost, релизы и контрольные суммы: https://github.com/deemru/chromium-gost/releases
- Сертификаты УЦ Минцифры: https://www.gosuslugi.ru/crt
  - RSA-корень и выпускающие: https://gu-st.ru/content/downloads/Russian_Trusted_Root_CA.cer,
    `Russian_Trusted_Sub_CA.cer`, `Russian_Trusted_Sub_CA_2024.cer`
  - ГОСТ 2025 (адреса из AIA самих сертификатов):
    http://nuc-cdp.digital.gov.ru/cdp/rootca_gost2025_d8485616c8db8142950c7c928bea37e711a5bdea.cer,
    http://nuc-cdp.digital.gov.ru/cdp/subca_gost2025_86cff9e065eb131a38478da511e2172b7ac025f1.cer
- ЛК ИП ФНС: https://lkip2.nalog.ru
- Рутокен, драйверы и PKCS#11 (`librtpkcs11ecp.so`): https://www.rutoken.ru/support/download/
- NixOS: `programs.nix-ld`, `services.pcscd`, `security.pki.certificateFiles` —
  https://search.nixos.org/options
