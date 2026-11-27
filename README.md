# 滨河学校 3D 校园漫游

可编辑的滨河学校外部模型，以及支持行走、飞行和加速的 Godot 4.6.3 工程。

## 下载 v0.33

- [Blender 外部模型 · .blend](https://github.com/Potato-killer-code/-/releases/download/v0.33/Binhe_Exterior_v0_33.blend)。用 Blender 5.3 打开。公开版保留校园几何和场地贴图，校名及楼名转换为网格，实拍参考和公告展板照片已移除。
- [完整 Godot 工程 · ZIP](https://github.com/Potato-killer-code/-/releases/download/v0.33/BinheCampus_Godot_v0.33.zip)。解压后用 Godot 4.6.3 导入 `GodotProject/project.godot`，按 F6 可运行当前场景，按 F5 运行项目。

`main` 分支可直接浏览 GDScript、场景和导出预设。运行请使用完整 ZIP，里面包含 `assets/campus.glb`。

## 漫游操作

- WASD 移动，鼠标转向。
- F 切换行走与飞行。飞行时 E 或空格上升，Q 下降。
- 按住 Shift 加速，按 M 返回菜单，按 R 回到起点。
- Web 支持触屏方向、转向、升降和加速。安装 Godot 4.6.3 导出模板后，可用工程内的 Web 预设导出。
