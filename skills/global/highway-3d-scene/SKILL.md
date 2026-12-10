---
name: highway-3d-scene
displayName: "🛣️ 公路 3D 场景（写实克制风）"
description: >
  Build photoreal, restrained 3D highway / expressway scenes for web (Three.js,
  Cesium) or offline render (Blender). Encodes art direction that reads as
  documentary and expensive rather than flashy: real PBR materials, one sun,
  atmospheric haze, low saturation, long-lens compression. Use when the user
  asks for 公路/高速/匝道/收费站 三维场景, 路网大屏, 交通数字孪生底图, or says
  "好看但不炫酷 / 不要赛博朋克 / 不要发光".
emoji: "🛣️"
license: MIT
---

# 公路 3D 场景（写实克制风）

给"公路/高速"这类题材做三维场景。核心命题不是"加特效"，而是**让它像一张工程纪录照片**：真实的比例、真实的材质、一个太阳、一层薄雾，克制到几乎没有存在感的后期。

适用于：交通大屏的 3D 底图、数字孪生路网、方案汇报的静帧/漫游、宣传片空镜。

## 三条铁律

1. **比例真实优先于好看**：车道 3.75m、护栏 0.75m、龙门架净空 6.5m。比例一错，再多材质也假。
2. **光只有一盏**：一个太阳 + 天空 HDRI 补光，不要三盏彩色补光。真实场景里没有"科技蓝轮廓光"。
3. **不炫酷 = 少即是多**：全片最多一个视觉重点（通常是路面延伸的透视线），其余全部退到中低对比。

## 禁止清单（一出现就不"高级"）

- ❌ 霓虹描边、发光轮廓、扫描线、能量流动粒子
- ❌ 蓝紫渐变天空 + 满屏 Bloom + 色差
- ❌ HUD 环形仪表、全息网格地面
- ❌ 高饱和"科技蓝"(#00A8FF 类) 大面积铺色
- ❌ 夸张景深/移轴、镜头光晕堆叠
- ❌ 卡通描边、低模游戏风（除非明确要求）

## 色板（低饱和，直接抄）

| 用途 | 色值 | 说明 |
|---|---|---|
| 沥青（干） | #2B2D2F | roughness 0.82, metalness 0 |
| 沥青（湿） | #23262A | roughness 0.18, 加反射 |
| 混凝土护栏 | #9A968C | roughness 0.9 |
| 波形梁护栏 | #B7B9B4 | metalness 0.65, roughness 0.45 |
| 标线 | #D9D4C5 | roughness 0.5，别用纯白 |
| 天空（阴天） | #B9BFC4 → #8E959B | 上浅下深 |
| 远山/远楼 | #6E7680 | 靠雾压低饱和 |
| 植被 | #4A5B45 | 别用荧光绿 |

主色相控制在 **200°–220°（冷灰蓝）**，饱和度 S < 25%，明度分层拉开即可。

## 光照配方

**首选：黄金时刻（日出后 40 分钟 / 日落前 40 分钟）**
- 太阳高度角 8°–15°，色温 4800–5200K
- 太阳强度 3–4（Three.js DirectionalLight，单位与 toneMapping 相关）
- 天空 HDRI（Poly Haven 的 kloofendal / syferfontein 系列）强度 0.6–1.0
- 环境光遮蔽靠 SSAO，不要靠提高 ambient

**备选：阴天**（更难做但更"工程"）
- 无直射光，纯 HDRI 照明，对比度全靠材质粗糙度差异
- 雾更重，远处直接吃掉

**色调映射**：ACESFilmic，exposure 0.9–1.1。不要用 Linear/Reinhard，会灰。

**雾**：FogExp2，density 0.0008–0.0025（按场景尺度调），颜色取天空地平线色。**雾是"贵感"的最大来源**，比任何后期都有效。

## 相机与构图（决定 80% 的观感）

| 镜头 | 机位 | 焦段 | 用法 |
|---|---|---|---|
| 迎面 | 路肩外 3m，高 1.4m | 85–135mm | 透视压缩，路面标线汇聚成引导线 |
| 俯拍 | 跨线桥/天桥，高 8–15m | 35–50mm | 展示路网结构、匝道曲线 |
| 隧道口 | 洞口外 20m，高 2m | 50mm | 明暗对比，洞口过曝 1/3 档 |

- 水平线放在画面 **下 1/3 或上 1/3**，不要居中
- 长焦压缩是"高级感"的关键：135mm 拍公路，远山和路面叠在一起
- 留白：天空占 40%–55%，别把画面塞满

## 真实尺寸速查（建模照这个来）

| 元素 | 尺寸 |
|---|---|
| 车道宽 | 3.75 m（城市 3.5 m） |
| 路肩/应急车道 | 2.5–3.0 m |
| 中央分隔带 | 1.0–2.0 m |
| 波形梁护栏高 | 0.75 m，立柱间距 4 m |
| 混凝土护栏高 | 0.81–1.1 m |
| 龙门架净空 | 5.5–6.5 m |
| 路灯杆高 | 10–12 m，间距 30–40 m |
| 标志牌 | 圆形禁令 φ0.6/0.8 m；方形 1×1 m 起 |
| 反光道钉 | 间距 15 m |
| 坡道纵坡 | 一般 ≤ 3%，最大 5% |

## 实现路径 A：Web（Three.js）

~~~js
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.0;
renderer.outputColorSpace = THREE.SRGBColorSpace;

scene.fog = new THREE.FogExp2(0x9aa3a8, 0.0012);
scene.environment = hdriTexture;          // Poly Haven, 1k 足够

const sun = new THREE.DirectionalLight(0xfff2df, 3.2);
sun.position.set(-120, 60, 80);
sun.castShadow = true;
sun.shadow.mapSize.set(2048, 2048);
sun.shadow.camera.far = 600;

// 后期：只要 SMAA + 极轻的 Bloom(0.05) + 轻微暗角，不要更多
~~~

要点：
- 路面用 **ambientCG** 的 Asphalt 贴图，tiling 按 1 贴图 = 4m 计
- 护栏/路灯/道钉用 **InstancedMesh**，10km 路段也不要超过 3 个 draw call
- 标线不要贴图，用单独的薄几何体（避免 z-fighting，抬 1–2mm）
- 车流用简化车模 + 低多边形，远车用 impostor
- 预算：1080p / 60fps，三角形 < 300 万，贴图 < 200MB

## 实现路径 B：Blender（出静帧/漫游）

- Cycles，GPU，采样 256–512，Denoise
- 物理天空 + 太阳灯，或 HDRI + 弱补光
- 相机 85mm / 135mm，film 36mm
- Filmic/AgX 色彩管理，曝光 -0.3 ~ +0.3
- 后期只在合成节点加：轻微 grain（0.02）、暗角（-0.1）、色差（0.002）**三样封顶**

## 验收清单（做完逐条打勾）

- [ ] 站在场景里，任意角度看都像真实公路，而不是"模型展览"
- [ ] 画面里没有一处自发光的装饰性元素（信号灯除外）
- [ ] 阴影方向、雾的方向、天空亮部三者一致
- [ ] 饱和度最高的是标线或植被，不是天空
- [ ] 远景区有大气衰减，不是硬切
- [ ] 车道数、标线、护栏、龙门架比例经得起对照实景照片
- [ ] 1080p 稳定 60fps（Web）或单帧渲染 < 10 分钟（Blender）
- [ ] 截图缩小到 25% 看，仍然有层次

## 常见翻车与修法

| 症状 | 原因 | 修法 |
|---|---|---|
| 像游戏不像照片 | 光比过大 + 无雾 | 降太阳强度、加 FogExp2 |
| 灰蒙蒙没质感 | 用了 Linear 色调映射 | 换 ACESFilmic，曝光 1.0 |
| 路面塑料感 | roughness 太低 + 无法线 | roughness 0.8+，加法线贴图 |
| 画面"炫" | 有多余发光/彩光 | 全部删掉，只留一盏太阳 |
| 远景很假 | 没有大气透视 | 雾色取地平线色，density 加倍 |
| 标线闪烁 | 与路面共面 | 抬 1–2mm 或 polygonOffset |
