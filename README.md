# HUSS FLICK (Flick mexanikasi asosida, o'z arenamiz)

Sniper FFA trenirovka o'yini: har bir kill'da **huss huss** ovozi chiqadi.

## Ishga tushirish (Studio)

Yangi bo'sh place och (inthistown bilan aralashib ketmasligi uchun), keyin:

```bash
cd ~/huss-flick && rojo serve
```

Studio > Plugins > Rojo > Connect > Play.

Boshqaruv: `LMB` otish, `RMB` ushlab turish = scope, `Shift+Chap` = dash, `WASD` harakat.

## Huss ovozi

Hozir `FlickConfig.HussSoundAssetId` bo'sh — kill popup chiqadi, ovoz chiqmaydi.
Ovoz uchun: Creator Hub'da Audio upload (`~/Downloads/huss_huss_huss_meme.mp3`),
chiqqan asset ID ni `src/shared/FlickConfig.luau` ga yoz, sync qilib Play bos.
