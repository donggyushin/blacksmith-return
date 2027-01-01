class_name SnowArt
extends RefCounted
## 눈싸움에서 함께 쓰는 눈의 빛깔입니다. 몸에 쌓인 눈(shaders/snow.gdshaderinc)과 같은 눈으로 보이게 맞춥니다.
## 하얀 땅 위에서는 하얀 눈이 보이지 않으므로, 흩어지는 눈에는 푸른 그늘빛을 섞습니다.

const LIT := Color(0.985, 0.985, 1.0)
const MID := Color(0.875, 0.915, 0.98)
const LOW := Color(0.64, 0.73, 0.88)
const DEEP := Color("7f97c9")
const BURST := [Color("ffffff"), Color("8fa8d8"), Color("c9d8f4")]      # 부서지는 눈(Fight.splash 는 빛깔을 셋 받습니다)
