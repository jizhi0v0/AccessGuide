# AccessGuide

[English](README.md) · [MIT](LICENSE) · Swift 6 · macOS 14+

在「系统设置」旁显示跟随窗口移动的步骤卡片。用户可以从卡片将当前应用拖入系统文件选择器，卡片会根据可见窗口变化切换高亮。内置引导针对 macOS 27.3，较早版本的内置流程返回 `.unavailable`，可提供自定义流程或保留现有引导。

## 接入

在 Xcode 选择「文件 → 添加软件包依赖项」，粘贴本仓库网址，选择 0.1.x 并链接 AccessGuide。也可以在本地执行 `swift test` 和 `./build.sh`，打开生成的 AccessGuide.app。体验时可在系统确认框取消。

在窗口控制器或 SwiftUI 模型中长期持有一个实例，说明用途后由用户点击触发。

```swift
import AccessGuide

@MainActor
final class Setup {
    private let guide = GuidePresenter()

    func showDiskInstructions() {
        guide.present(.fullDiskAccess) { result in
            // 通过应用自己的权限检测更新界面。
        }
    }

    func stop() { guide.dismiss() }
}
```

- `.fullDiskAccess` 引导完全磁盘访问，包括仅选择文件夹的分支。
- `.appManagement` 引导 App 管理，`.screenRecording` 引导屏幕录制。
- `guide.presentAppControl(for: "示例编辑器")` 引导用户仅选择指定应用。名称只用于提示，实际范围由用户在系统设置中决定。
- `.deviceControl` 仅适用于确实需要全局控制的场景。两种控制引导都会在 macOS 27.3 及以后调用辅助功能请求接口。磁盘访问与 App 管理不会触发该请求。

## 多语言与扩展

自定义流程可用 `var dragStepIndices: Set<Int> { [1] }` 为第二行预留拖拽图标位置。返回 `dragApp: true` 时图标淡入，文字位置不变。默认集合为空，未声明的行仍能显示图标，但文字可能重新换行。

默认跟随语言偏好，支持简繁中文、英语、日语、韩语、法语、德语和西班牙语。通过 `GuideStrings(language: "zh-Hans", overrides: ["back": "返回设置"])` 覆盖语言或单条文案。保留 `{app}` 和 `{target}`，分别表示申请权限的宿主和受控应用。拖拽源始终是宿主应用。

用 `GuideStyle` 调整强调色与宽度。实现 `GuideFlow` 可以接入其他流程，定义目标窗口所属应用、打开动作、步骤与状态转换。参见[完整示例](README.md#define-another-flow)。每次传入新的流程实例，行号从零开始。主线程定期调用更新方法，避免在其中阻塞等待。

## 验证范围与限制

**引导结束不代表授权成功。** 请保留应用原有的权限检测，确认后调用 `dismiss()`。窗口关闭或宿主不再需要引导时也应主动结束。重复调用会替换旧流程。

组件只根据窗口进程、层级、尺寸、时间和拖放结果推断步骤，不读取窗口标题、不截屏、不输入凭据、不代替用户确认。切换设置页面、显示布局变化、系统改版均可能导致误判，请在系统弹窗核对应用与权限范围。

在英文 macOS 27.3 RC 虚拟机中验证至系统认证阶段。未验证最终授予权限和录屏重启提示。译文可能与系统实际用语不同。
