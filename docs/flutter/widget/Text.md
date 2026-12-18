# Text

## Text

```dart
class TextDemo1 extends StatelessWidget {
  
  final TextStyle _textStyle = const TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.bold, //FontWeight是个类
    fontStyle: FontStyle.italic, //斜体
    color: Colors.red, //Colors是个类
    //decoration: TextDecoration.none,//文字的下方出现了两条黄色下划线的处理
  );

  final String _teacher = 'Michael';
  final String _title = 'Flutter进阶';

  const TextDemo1({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Text(
      //Text的构造方法，下面都是Text的成员属性，只能赋值一次，在别的地方不能修改。
      //title
      '<$_title> -- $_teacher。圣诞快乐附近的路口；法兰克福家里快放假了；房价多少了；房价的快乐分会更加好盖好科技股和奋斗科技护肤隔开；发赶快发货感觉快疯了和姑父健康联合国将宽带发了个',
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      //文字方向 从左到右 必须得有一个方向
      style: _textStyle,
      maxLines: 3,
      overflow: TextOverflow.ellipsis, //显示省略号
    );
  }
}
```

### 大字号与显示大小适配

**让布局跟随可用空间，保留用户选择的字号。** 先分别调大系统的“字体大小”和“显示大小”，再同时调大两项。两者会造成不同的布局压力。

- **字体大小**影响文字实际占用的宽高。普通 `Text` 默认跟随系统。Android 14 起支持非线性字体缩放，不同字号的放大倍数可能不同。需要手动测量时，使用 [MediaQuery.textScalerOf(context)](https://api.flutter.dev/flutter/widgets/MediaQuery/textScalerOf.html) 和实际样式。详见 [Flutter 的 Android 字体缩放说明](https://docs.flutter.dev/release/breaking-changes/android-14-nonlinear-text-scaling-migration)。
- **显示大小**调大时，同一块屏幕能容纳的逻辑像素通常会减少。弹窗、分屏和带内边距的卡片还会进一步限制内容区域。用 `LayoutBuilder` 获取父级实际提供的宽高。详见 [Flutter 自适应布局](https://docs.flutter.dev/ui/adaptive-responsive/general)。

#### 应用内字号选择

默认保留系统字号。如果用户希望只改变当前应用，可在设置中提供「跟随系统」和几个固定比例。用 [MaterialApp.builder](https://api.flutter.dev/flutter/material/MaterialApp/builder.html) 在导航器上方统一设置，页面、弹窗和底部选择器都能继承。

下面的 `fixedScale` 为 `null` 时跟随系统，为 `1.0` 或 `1.15` 时使用标准字号或 115%。宿主在用户选择后保存该值并重建 `MaterialApp`，下次启动先读取偏好。

```dart
Widget buildApp(Widget home, double? fixedScale) {
  return MaterialApp(
    home: home,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: fixedScale == null ? null : TextScaler.linear(fixedScale),
      ),
      child: child!,
    ),
  );
}
```

[copyWith](https://api.flutter.dev/flutter/widgets/MediaQueryData/copyWith.html) 在参数为 `null` 时保留上层的缩放策略。[TextScaler.linear](https://api.flutter.dev/flutter/painting/TextScaler/TextScaler.linear.html) 直接对基础字号应用固定比例，系统字号为 200% 时选择 115%，最终仍为 115%。显示大小会继续影响可用宽高，布局仍要适应窄屏。

#### 让布局按内容换行

普通表单可用 `Expanded` 或 `Flexible` 为长文本留出空间。独立的标签和按钮可用 `Wrap` 自动换行。需要保持两列对齐时，先检查每列能否容纳完整内容，空间不足就整组改为上下排列。

下面的示例只测量两个短标签。测量与绘制使用相同的样式和系统缩放，外层需要提供有限宽度。

```dart
import 'package:flutter/widgets.dart';

Widget periodLabels(BuildContext context, String start, String end) {
  const gap = 12.0;
  final style = DefaultTextStyle.of(context).style;
  final painter = TextPainter(
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  );
  double widthOf(String value) {
    painter.text = TextSpan(text: value, style: style);
    painter.layout();
    return painter.width;
  }

  final requiredWidth = widthOf(start) + gap + widthOf(end);
  painter.dispose();

  return LayoutBuilder(
    builder: (context, constraints) {
      final labels = [Text(start, style: style), Text(end, style: style)];
      if (requiredWidth <= constraints.maxWidth) {
        return Row(spacing: gap, children: labels);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: labels,
      );
    },
  );
}
```

#### 弹窗和滚轮

- 使用 `SafeArea` 避开系统操作区。把取消、确认放在可滚动内容外，正文用 `Flexible` 接收剩余高度。高度不足时先减少留白和滚轮可见行数，仍放不下时再允许正文滚动。
- 日期、金额等关键值要完整。先调整排列方式，再考虑仅对无法换行的单个数字使用 `FittedBox(fit: BoxFit.scaleDown)`。避免为个别组件强制锁定全应用的字号。
- 滚轮保存选中的日期或索引。行高改变后用该索引重新定位，原来的像素偏移可能已经对应另一项。控制器由所属组件创建并释放。

#### 回归检查

建议至少覆盖常规宽度和 320dp 窄屏，分别用默认、150%、200% 字号验证。再测横屏、系统粗体、三键导航，以及弹窗打开期间切换字号。Widget 测试应在自动滚动前检查关键控件能否命中，并实际拖动、确认和取消。线性缩放的测试不能代替 Android 系统字体下的验证。参见 [Flutter 无障碍界面指南](https://docs.flutter.dev/ui/accessibility/ui-design-and-styling)。

## RichText

普通富文本优先用 `Text.rich` 继承当前字号。直接构建 [RichText](https://api.flutter.dev/flutter/widgets/RichText-class.html) 时，显式传入当前的 `textScaler`。

```dart
RichText(
  textScaler: MediaQuery.textScalerOf(context),
  text: TextSpan(
    children: <TextSpan>[
      TextSpan(
        text: '我们重视您的隐私，在您使用应用前请阅读我们的隐私政策。点击“同意”即表示您同意我们的',
        style: TextStyle(color: Colors.black),
      ),
      TextSpan(
        text: '《隐私政策》',
        style: TextStyle(color: Colors.blue),
        recognizer: TapGestureRecognizer()
          ..onTap = () {
            // Navigate to the privacy policy webpage
          },
      ),
      TextSpan(
        text: '。',
        style: TextStyle(color: Colors.black),
      ),
    ],
  ),
),
```

