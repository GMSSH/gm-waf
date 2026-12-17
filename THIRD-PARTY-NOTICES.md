# Third-Party Open Source Notices & Data Licensing

`GM WAF` (GM Web Application Firewall) Free Community Edition incorporates the following open-source third-party components under permissive licenses (Apache-2.0, MIT, BSD-3-Clause, ISC).

## 1. Backend Engine Dependencies

| Component | License | Project |
| :--- | :--- | :--- |
| Coraza WAF (`github.com/corazawaf/coraza/v3`) | Apache-2.0 | https://github.com/corazawaf/coraza |
| OWASP Core Rule Set v4 (`github.com/corazawaf/coraza-coreruleset/v4`) | Apache-2.0 | https://github.com/coreruleset/coreruleset |
| libinjection-go (`github.com/corazawaf/libinjection-go`) | BSD-3-Clause | https://github.com/corazawaf/libinjection-go |
| modernc.org/sqlite (`modernc.org/libc`, `modernc.org/mathutil`, `modernc.org/memory`) | BSD-3-Clause | https://gitlab.com/cznic/sqlite |
| google/uuid (`github.com/google/uuid`) | BSD-3-Clause | https://github.com/google/uuid |
| google.golang.org/protobuf | BSD-3-Clause | https://github.com/protocolbuffers/protobuf-go |
| tidwall/gjson, tidwall/match, tidwall/pretty | MIT | https://github.com/tidwall/gjson |
| petar-dambovaliev/aho-corasick | MIT | https://github.com/petar-dambovaliev/aho-corasick |
| valllabh/ocsf-schema-golang | Apache-2.0 | https://github.com/valllabh/ocsf-schema-golang |
| magefile/mage | Apache-2.0 | https://github.com/magefile/mage |
| dustin/go-humanize | MIT | https://github.com/dustin/go-humanize |
| mattn/go-isatty | MIT | https://github.com/mattn/go-isatty |
| ncruces/go-strftime | MIT | https://github.com/ncruces/go-strftime |
| remyoudompheng/bigfft | BSD-3-Clause | https://github.com/remyoudompheng/bigfft |
| rsc.io/binaryregexp | BSD-3-Clause | https://github.com/rsc/binaryregexp |
| golang.org/x/{net,sync,sys,exp} | BSD-3-Clause | https://cs.opensource.google/go/x |

## 2. Web Console UI Dependencies & Icons

| Component | License | Project |
| :--- | :--- | :--- |
| Vue 3 / Vue Router / Pinia / VueUse / vue-i18n | MIT | https://vuejs.org |
| Naive UI (`naive-ui`) | MIT | https://www.naiveui.com |
| Tailwind CSS (`tailwindcss`) | MIT | https://tailwindcss.com |
| pinia-plugin-persistedstate | MIT | https://github.com/prazdevs/pinia-plugin-persistedstate |
| @imengyu/vue3-context-menu | MIT | https://github.com/imengyu/vue3-context-menu |
| SortableJS (`sortablejs`) | MIT | https://github.com/SortableJS/Sortable |
| DOMPurify (`dompurify`) | Apache-2.0 / MPL-2.0 | https://github.com/cure53/DOMPurify |
| highlight.js | BSD-3-Clause | https://highlightjs.org |
| world-atlas (`countries-110m.json`, Natural Earth public domain) | ISC / Public Domain | https://github.com/topojson/world-atlas |
| topojson-client | ISC | https://github.com/topojson/topojson-client |
| gm-app-sdk | ISC | https://www.npmjs.com/package/gm-app-sdk |
| Lucide Icons (selected UI vector icons) | ISC | https://lucide.dev |
| Tabler Icons (selected UI vector icons) | MIT | https://tabler.io/icons |

## 3. Offline GeoIP Database (`ip.dat`) Notice

This distribution **does not bundle or redistribute** any proprietary `ip.dat` binary database.
At runtime, GM WAF discovers an operator-provided or GMSSH host-installed offline GeoIP database at `/opt/gm/waf/ip.dat` (or via `GMWAF_IP_DAT`). Operators deploying or redistributing builds must ensure they hold an appropriate license for the GeoIP dataset installed on the host.
