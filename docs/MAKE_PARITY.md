# Make 3.3.5 参数解剖与本项目对照

## 0. 取样

| 项 | 值 |
|---|---|
| 源 | `http://make.amg456.com`（Origin: Make，Suite: stable） |
| 包 | `com.amg456.make` |
| 版本 | 3.3.5（arm64e 构建） |
| 文件 | `pool/6b0947eabb2fad3f8b052c25/com.amg456.make_3.3.5_iphoneos-arm64e.deb` |
| 大小 | 18,695,300 bytes |
| SHA256 | `77b283da3cdbe83c625612f8761c0ee3b30979fef58bcf192dc53e23e4408bcf` |
| 依赖 | `mobilesubstrate` |

包内结构（节选）：

```
Applications/Make.app/
  HookPayload/make.dylib        3,145,520 B   注入层本体
  HookPayload/make.plist                      Filter: com.apple.UIKit, com.apple.Preferences
  model.plist                                 95 个机型
  systemVersion.plist                         251 个系统版本
  RegionDefaults.plist / chinaCities.plist    地区与城市
  CountrySceneAttribution.plist               场景归属
  MobileCountryCode.plist                      MCC 表
  MemoryHide/fjmem.plist                      27 个韩国金融/支付 App 的隐藏名单
  KeyForge.plist                              BaseURL（授权服务）
  BuildGuard.plist                            epoch / stamp / stampBeijing
  PlugIns/MakeVPN.appex                       网络扩展
  APIService/                                 api-budget / install.sh / launch.sh
  TrollFools/                                 TrollStore 注入路径
```

## 1. 参数总表（全部来自二进制字符串与 plist）

### 身份

| Make 字段 | 证据 | 网页可见 | 本项目 |
|---|---|---|---|
| `SerialNumber` / `IOPlatformSerialNumber` | 字符串 + `MobileGestalt` 调用 | 否 | `MakeProfile.serial` |
| `IOPlatformUUID` | 同上 | 否 | `ioPlatformUUID` |
| `IDFV` | `UIDevice.identifierForVendor` | 否 | `idfv` |
| `IDFA` / `UMIDFA` / `advertisingIdentifier` | `$idfa`、`TapanRiskIdentity.signedIDFA` | 否 | `idfa` + 注入 |
| `OpenUDID` | 字符串 | 否 | `openUDID` |
| `SoulBootTime` / `SoulInitTime` / `BootTime` | 派生种子（`Brightness,IOPlatformUUID,SerialNumber,IDFV,SoulInitTime`） | 否 | `bootTime` / `uptimeSeconds` |
| `CaidDisk` / `CaidMemory` / `WyCaid` | 字符串 | 否 | 同名字段 |
| `UsbSerialNumber` | 字符串 | 否 | 未建字段 |

### 硬件

| Make 字段 | 证据 | 网页可见 | 本项目 |
|---|---|---|---|
| 机型 / 系统版本 | `model.plist` 95 项、`systemVersion.plist` 251 项 | 仅通过 UA 间接 | 机型 + 版本 → UA |
| `BatteryLevel` / `BatteryState` / `BatteryCharging` / `BatteryMah` | `UIDevice.batteryLevel` 等 | 否（iOS 不给 Web Battery） | `batteryLevel` 等 |
| `DiskSpace` / `DiskFreeSpace` | `NSURLVolumeTotalCapacityKey` | 否 | `diskTotalGB` / `diskFreeGB` |
| `Brightness` / `OutputVolume` | `UIScreen.brightness`、`AVAudioSession.outputVolume` | 否 | `brightness` / `volume` |
| `SystemUptime` | `NSProcessInfo.systemUptime` | 否 | `uptimeSeconds` |

### 网络

| Make 字段 | 证据 | 网页可见 | 本项目 |
|---|---|---|---|
| `MACAddress` / `MACAddress_WLAN` / `WifiMac` | 字符串 + `CNCopyCurrentNetworkInfo` | 否 | `macWLAN` |
| `SSID` / `SSIDDATA` / `BSSID` | 同上 | 否 | `ssid` / `bssid` |
| `WiFiRSSI` / `SignalBars` / `SignalLevel` | 同上 | 否 | `wifiRSSI` |
| `CarrierName` / `MCC` / `MNC` / `ISO` | `CTCarrier` 五个方法 | 否 | `carrier*` |
| `NAME_CELL_ID` | 字符串 | 否 | `cellID` |

### 定位

| Make 字段 | 证据 | 本项目 |
|---|---|---|
| `Latitude` / `Longitude` / `LatitudeRef` / `LongitudeRef` | 字符串 + 场景表 | `latitude` / `longitude` / `countryScene` |

### 语言 / 时区

| Make 钩子 | 证据 | 本项目 |
|---|---|---|
| `ep_currentLocale` / `ep_autoupdatingCurrentLocale` / `setLocale:` | `NSLocale` 钩子 | `locale` |
| `ep_defaultTimeZone` / `ep_systemTimeZone` / `setTimeZone:` | `NSTimeZone` 钩子 | `timezone` |
| `ep_preferredLanguages` / `preferredLanguages` | 字符串 | `languages` |
| `fakeLocaleCalendar` | 字符串 | 未单列（随 locale 走） |

## 2. Web 层：Make 到底做了什么

二进制里只有 4 段 Web 逻辑，全部可读：

**① Canvas 噪声（`EP_DW_WEBF_191`）**

```js
(function(){/*EP_DW_WEBF_191*/var s=%u,n=%u;
function z(d){if(!d||!d.data)return;var p=d.data;
  for(var i=0;i<p.length;i+=4){if(((i+s)&7)===0){p[i]=(p[i]+n)&255;p[i+1]=(p[i+1]+(s&3))&255;}}}
var g=CanvasRenderingContext2D.prototype.getImageData;
CanvasRenderingContext2D.prototype.getImageData=function(){var x=g.apply(this,arguments);z(x);return x;};
// toDataURL / toBlob 走同一套 z()
})();
```

注意 `i` 步长是 4，`(i+s)&7` 只可能在 `s % 4 == 0` 时命中——**种子不是 4 的倍数时，这段代码一个像素都不改**。这是原包的真实行为，本项目原样保留并写进了测试。

**② WebGL 两个常量**

```js
if (k === 37445) return "Apple " + s.toString(16);
if (k === 37446) return "ANGLE (Apple, %u)";
```

只改 `UNMASKED_VENDOR_WEBGL` / `UNMASKED_RENDERER_WEBGL`，`VENDOR` / `RENDERER` 不动。

**③ Capacitor 插件垫片**

拦截 `SplashScreen.hide`、`StatusBar.setStyle`、`AdMob.*`、`requestConsentInfo`，让混合页面里的广告/启动屏调用直接成功——这是给容器类 App 用的，不是给浏览器用的。

**④ `HTTP.inject.idfa`**

原生层在表单/JSON/JSON 数组请求里补 IDFA 字段（`%@"idfa":"%@"`、`%@idfa=%@&advertising_id=%@`）。本项目用 JS 在 XHR / fetch 层复刻同样的行为。

**⑤ WebKit companion hooks**

字符串里明确出现 `com.apple.WebKit.WebContent`、`com.apple.WebKit.Networking`、`com.apple.WebKit.GPU`、`enableWebKitCompanionHooks`、`Library/Caches/com.apple.WebKit`——说明它确实往 WebKit 的伴生进程里注入。

> 这修正了之前"改机对 Via 一定无效"的判断：注入是可能的，Via 不生效更可能是 per-app 配置没命中 / 版本不匹配 / 只对白名单 App 生效，而不是架构上做不到。

## 3. 结论

Make 的指纹 = **90% 原生身份 + 10% 定点适配**（拼多多 selector、韩国 27 个金融 App 的隐藏名单、Capacitor 容器垫片）。它的 Web 层很薄：Canvas 一条公式、WebGL 两个常量、IDFA 注入。

本项目做的事：

1. **原样复刻**它的 Web 层（同一公式、同一字符串格式、同一注入语义），可以 1:1 对照。
2. **补齐它没做的 Web 面**：navigator 全字段、时区（含夏令时）、屏幕/DPR、Audio、WebRTC、UA-CH、`[native code]` 伪装。
3. **保留它的身份字段**（Serial/IDFV/IDFA/MAC/运营商/电量……）作为配置项——但明确标注：这些字段网页读不到，写进浏览器是为了参数对齐，不是为了让网站看见。
4. **不做它做的**：不注入第三方 App、不做授权校验、不做 VPN/隐藏名单——那是改机软件的职责，不是浏览器的。
