# Python 基础语法学习笔记

**第一遍**先读一至三，弄懂变量、字符串和条件；**第二遍**读四至六，练习把循环和函数拆开，再做[自测](#quiz)。第七至十一节是进阶和标准库，读代码时按需查阅。

| 看到的写法 | 知识点 | 去哪里看 |
| --- | --- | --- |
| `for ... in`、`range`、`enumerate`、`any`、`all`、`join` | 循环、推导式、生成器 | [五、逐项处理](#loops) |
| `def`、`return`、`lambda`、`sorted`、`import`、`__name__` | 函数、排序、模块、入口 | [六、函数和模块](#functions) |
| `class`、`self`、`@dataclass`、`Optional` | 对象、字段、类型提示 | [七、类与对象](#classes) |
| `raise`、`try`、`except`、`finally`、`with` | 异常、资源管理 | [八、出错与收尾](#errors) |
| `Path`、`os.environ`、`encode`、`0o700` | 路径、环境变量、编码、文件权限 | [九、文件操作](#library) |
| `json`、`datetime`、`re` | 结构化数据、日期、正则表达式 | [十、处理数据](#data) |
| `argparse`、`subprocess` | 解析命令行参数、运行外部程序 | [十一、命令行](#cli) |

示例里 `#` 后面的文字是注释。

<a id="basics"></a>

## 变量、类型与调用

### 1. `=` 给值起名字，`print()` 显示结果

```python
name = "小林"
age = 18
student = True
nickname = None

print(name)        # 小林
print("name")      # name
print(type(age))   # <class 'int'>
```

- `name` 是变量名，`"小林"` 是字符串。引号告诉 Python 这是文字，所以 `print("name")` 不会去找变量。
- `None` 表示没有值，和空字符串 `""` 是两回事。
- `print(type(age))` 从里面读：先用 `type(age)` 得到类型，再把结果交给 `print` 显示。

变量不用先声明类型。`MAX_COUNT = 10` 这样的全大写名字表示约定不再修改的常量。

### 2. `+` 和 `+=`：相加还是拼接，取决于类型

```python
count = 2
count += 3
print(count)              # 5
print("2" + "3")          # 23
print("共" + str(count) + "本")  # 共5本
```

对这里的整数，`count += 3` 相当于 `count = count + 3`。`str(count)` 把数字变成文字。

| 常用内置函数 | 例子 |
| --- | --- |
| `input("年龄：")` | 读取一行，输入 18 得到字符串 `"18"` |
| `int("18")`、`bool("")` | 分别得到整数 `18` 和布尔值 `False`。`int("abc")` 会抛出 `ValueError` |
| `isinstance("18", str)` | 判断值是否属于指定类型，结果为 `True` |
| `type(18).__name__` | 获取类型名 `"int"` |

### 3. 点号和圆括号：`对象.属性` 与 `对象.方法()`

对象就是程序正在处理的一个值。**属性**可以理解为它带着的信息，**方法**是它提供的操作。写 `对象.名称` 取得属性，加上 `()` 才会调用取得的函数或方法。

```python
word = "hello"
print(len(word))                 # 5
print(word.upper())              # HELLO
print(word.upper().endswith("O"))  # True。连续调用叫作**方法链**，从左往右读：先得到 `"HELLO"`，再判断它是否以 `"O"` 结尾。
print(word)                      # hello
```

这些方法返回新字符串，原值不变。

<a id="strings"></a>

## 字符串：取一段、换文字、拼句子

### 1. 索引 `[i]` 与切片 `[开始:结束]`

```python
text = "春夏秋冬"
print(text[0])     # 春
print(text[-1])    # 冬
print(text[1:3])   # 夏秋
print(text[:2])    # 春夏
print(text[2:])    # 秋冬
print(text[:-2])   # 春夏
```

| 字符 | 春 | 夏 | 秋 | 冬 |
| --- | --- | --- | --- | --- |
| 从左数 | 0 | 1 | 2 | 3 |
| 从右数 | -4 | -3 | -2 | -1 |

索引取一个元素，切片取一段，**包含开始位置，不包含结束位置**。

`[:-2]` 取出除最后两个元素外的部分。

### 2. `\n`、`\r`、`\\` 与 `endswith()`

字符串里的反斜杠可以引出特殊字符。`\n` 是换行，`\r` 是回车，`\r\n` 是两个字符，`\0` 是空字符，不是数字 `0`，也不是空字符串。要表示一个反斜杠，普通字符串中写 `"\\"`。

```python
text = " 茶 \r\n"
print(len(text))                 # 5
print(text.endswith("\r\n"))     # True
print(repr(text[:-2]))           # ' 茶 '
print(repr(text.strip()))        # '茶'
```

`repr()` 让你看清首尾空格的边界。`[:-2]` 无条件去掉最后两个字符，`strip()` 则去掉两端的空白。

### 3. `replace()`、`format()` 与相邻字符串

```python
title = "红茶"
print(title.replace("红", "绿"))   # 绿茶
print("{}有{}杯".format(title, 2))  # 红茶有2杯
message = ("今天"
           "有雨")
print(message)                    # 今天有雨
print("第 {:02d} 杯".format(3))    # 第 03 杯
```

单引号、双引号都可以包住字符串。`replace(旧文字, 新文字)` 做替换。`format` 把参数依次填入字符串里的 `{}`。`{:02d}` 表示十进制整数至少占两位，不足时在左边补零。括号中相邻的字符串字面量会自动拼接，中间不会自动加空格或换行。

<a id="conditions"></a>

## 条件判断

### 1. `if / elif / else`、冒号和缩进

```python
score = 85
if score >= 90:
    print("优秀")
elif score >= 60:
    print("通过")
else:
    print("继续练习")
print("结束")
```

输出：

```text
通过
结束
```

冒号 `:` 后面是属于该分支的代码，通常缩进 4 个空格。

### 2. `is` 和 `in` 的区别

| 写法 | 怎么读 |
| --- | --- |
| `x is None`、`x is not None` | 判断 x 是不是 `None`。`is` 比较对象身份，比较文字或数字的值用 `==` |
| `"茶" in "红茶"`、`"水" not in "红茶"` | 判断包含与不包含，这两项结果都是 `True` |

### 3. 真假值、`not`、`and`、`or`

`False`、`None`、数字零、空字符串和空容器在条件中都视为假。`"0"` 和 `" "` 有字符，所以视为真。

```python
name = ""
print(not name)           # True
print(name is not None)   # True
print(name or "访客")     # 访客
print("小林" or "访客")   # 小林
print(0 <= 3 and 3 <= 5)  # True
```

`not` 把真假取反。`and` 遇到假值就停止，`or` 遇到真值就停止，这叫**短路**。例如 `items = []` 时，`if items and items[0] == "茶":` 不会访问不存在的第一个元素。如果没遇到让它们停止的值，就返回最后一项。

### 4. 条件表达式：`满足时的值 if 条件 else 不满足时的值`

```python
price = 0
shown = price if price is not None else "价格未知"
print(shown)  # 0
```

先看中间的条件。这里 `0` 不是 `None`，所以取左边的 `price`。

<a id="containers"></a>

## 容器与解包：看懂 `[]`、`()`、`{}` 和 `**`

### 1. 一组数据选哪种容器？

| 类型 | 写法 | 适合做什么 |
| --- | --- | --- |
| 列表 `list` | `["茶", "水", "茶"]` | 按顺序存放数据，能增删、能重复 |
| 元组 `tuple` | `("茶", 3)` | 把一组对应的值放在一起，不能替换其中的元素 |
| 字典 `dict` | `{"茶": 3, "水": 2}` | 按键查值，如按商品名查单价 |
| 集合 `set` | `{"茶", "水"}` | 去重、判断某项是否存在，不依赖顺序 |

空列表写 `[]`，空元组写 `()`，空字典写 `{}`，空集合要写 `set()`。`("茶")` 仍是字符串，`("茶",)` 才是只有一个元素的元组。

### 2. 列表追加：`append` 加一项，`extend` 逐项加

```python
a = ["茶"]
a.append(["水", "奶"])
print(a)  # ['茶', ['水', '奶']]

b = ["茶"]
b.extend(["水", "奶"])
print(b)  # ['茶', '水', '奶']
```

两个方法都会修改原列表，返回值都是 `None`。

### 3. 字典：`[键]`、`get()` 和 `**` 展开

```python
prices = {"茶": 3, "水": 2}
prices["奶"] = 5
print(prices["茶"])            # 3
print(prices.get("果汁", 0))   # 0
print("水" in prices)          # True

sale = {**prices, "茶": 1}
print(sale["茶"], prices["茶"])  # 1 3
```

- `prices["奶"] = 5` 在键不存在时新增，已存在时改值。直接读取不存在的键会抛出 `KeyError`。`get(键, 默认值)` 只在**键不存在**时返回默认值，不会把该键写入字典。
- 对字典使用 `in` 检查的是键。
- `{**prices, "茶": 1}` 先把原字典的键值对展开到新字典，再用后写的值覆盖同名键。两个字典独立，但嵌套的列表等对象仍可能共享，这叫浅拷贝。

### 4. 解包赋值：`a, b = 一对值`

```python
item = ("红茶", 3)
name, price = item
print(name)   # 红茶
print(price)  # 3
```

这里把两个元素依次交给两个变量，等同于分别写 `name = item[0]` 和 `price = item[1]`。这种写法要求左右数量对应。下一节的 `for name, price in ...` 就是每轮循环都这样拆一次。

### 5. 引用和副本：为什么改了一个，另一个也变了？

```python
items = ["茶"]
alias = items
copy = list(items)
alias.append("水")
print(items)  # ['茶', '水']
print(copy)   # ['茶']
```

`alias = items` 让两个名字指向同一个列表；`list(items)` 才会新建一个外层列表。如果要边遍历边从原列表删除元素，可以遍历副本。

| 常用操作 | 含义 |
| --- | --- |
| `items.remove("茶")`、`items.clear()` | 删除第一个匹配项、清空列表。字典也支持 `clear()` |
| `["茶"] + ["水"]` | 拼成新列表 `["茶", "水"]` |
| `groups.setdefault("饮品", []).append("茶")` | 若字典中没有这个键，先存入空列表；再向该键对应的列表追加一项 |
| `tags.add("茶")`、`tags.update(["水", "茶"])` | 向集合添加单项、多项。重复值只留一份，比较集合是否相等时不看顺序 |

<a id="loops"></a>

## 循环和生成器：把长表达式拆成小步骤

### 1. `for ... in ...` 与 `range(开始, 结束, 步长)`

```python
for char in "红茶":
    print(char)  # 先输出 红，再输出 茶

for i in range(0, 6, 2):
    print(i)     # 依次输出 0、2、4
```

`for` 每轮从右边取一项交给左边的变量。`range(0, 6, 2)` 从 0 开始，每次加 2，到 6 之前停止。`range(3)` 省略起点和步长，依次给出 0、1、2。

如果既要编号又要元素，用 `enumerate`。`continue` 跳过本轮剩余语句，下一轮照常执行：

```python
for index, name in enumerate(["茶", "", "水"], start=1):
    if not name:
        continue
    print(index, name)  # 依次输出 1 茶、3 水
```

默认从 0 编号，`start=1` 改为从 1 开始。这里编号先产生，再跳过空字符串，所以没有第 2 行。解包时有意不用的值常命名为 `_`，它仍是普通变量。

### 2. `items()` 和 `join()`：先看普通循环，再看简写

```python
prices = {"茶": "3", "水": "2"}
parts = []
for name, price in prices.items():
    parts.append(name + "=" + price)
print("，".join(parts))  # 茶=3，水=2
```

`items()` 每次给出一对键和值。第一轮得到 `"茶"` 和 `"3"`，第二轮得到 `"水"` 和 `"2"`。

也可以不显式创建 `parts` 列表：

```python
prices = {"茶": "3", "水": "2"}
text = "，".join(name + "=" + price for name, price in prices.items())
print(text)  # 茶=3，水=2
```

中间的 `表达式 for 变量 in 一组数据` 叫**生成器表达式**。它按需逐个给出结果，作为唯一的函数参数时不用再套一层圆括号。读这句时先看右边的 `for`（从哪取值），再看左边的拼接（每次产生什么），最后看外层的 `join`（怎样合并）。

### 3. `any()` 与 `all()`：有一个，还是全都？

```python
scores = [85, 52, 90]
print(any(score < 60 for score in scores))   # True
print(all(score >= 60 for score in scores))  # False
```

`any` 找到一个真值就返回 `True`，`all` 找到一个假值就返回 `False`。如果数据为空，`any([])` 为 `False`，`all([])` 为 `True`。要检查“至少有一项且全部合格”，还要先检查数据是否为空。

### 4. 推导式和生成器表达式的区别

```python
names = [" 茶 ", "", "水", "茶"]
clean = [name.strip() for name in names if name.strip()]
unique = {name.strip() for name in names if name.strip()}
stream = (name.strip() for name in names if name.strip())

print(clean)         # ['茶', '水', '茶']
print(len(unique))   # 2
print(list(stream))  # ['茶', '水', '茶']
print(list(stream))  # []
```

从 `for` 开始读：逐项取名字，末尾的 `if` 筛掉去除空白后为空的项，最左边的表达式决定留下什么。`[...]` 立即收集成列表，`{...}` 在这里收集成集合并去重；`(...)` 按需产生结果。第一次 `list(stream)` 已经取完所有项，第二次不会自动从头开始。

实际开发中如何选择：

- 需要保存结果、重复使用、按下标访问，使用列表推导式。
- 需要去重、判断元素是否存在，使用集合推导式。
- 数据量很大，只需要遍历一次，使用生成器表达式。

<a id="functions"></a>

## 函数和模块

### 1. `def` 定义，`()` 调用，`return` 返回

```python
def greet(name, excited=False):
    """根据名字生成一句问候。"""
    end = "！" if excited else "。"
    return "你好，" + name + end

print(greet("小林"))                 # 你好，小林。
print(greet("小林", excited=True))   # 你好，小林！
```

- `return` 结束这次函数调用，把结果交给调用者；`print` 才把结果显示出来。不写 `return` 且正常执行到末尾，函数返回 `None`。
- 默认值在定义函数时计算一次。需要每次调用都得到新列表时，用 `None` 作默认值，再在函数里创建 `[]`，不要把同一个空列表当默认参数反复使用。
- `return name, count` 会把两个值组成元组，调用者可写 `name, count = summarize()` 解包接收。
- 模块、类或函数体开头的字符串是文档字符串，可以用 `greet.__doc__` 查看。三引号可用于多行字符串，并不等于 `#` 注释。

### 2. 嵌套函数：在 `def` 里面再写 `def`

```python
def welcome(name):
    def display(value, default):
        return value or default

    return "欢迎，" + display(name, "访客")

print(welcome(""))  # 欢迎，访客
```

如果内部函数用到了外层的变量，即使外层调用已经结束，它也能记住这些值。这叫**闭包**。

```python
def make_greeting(prefix):
    def greet(name):
        return prefix + name
    return greet

hello = make_greeting("你好，")
print(hello("小林"))  # 你好，小林
```

`return greet` 返回函数本身，`hello("小林")` 才调用它。把一个函数交给另一个函数，让对方在需要时调用，叫作**回调**。下面的排序规则就是一个例子。

### 3. `sorted` 与 `lambda`：按指定字段排序

```python
rows = [("小林", 80), ("小雨", 95), ("小安", 90)]
ordered = sorted(rows, key=lambda item: item[1], reverse=True)
print(ordered)  # [('小雨', 95), ('小安', 90), ('小林', 80)]
```

`sorted` 返回新列表，不改变 `rows`。`key` 接收提取排序依据的函数。

### lambda 匿名函数

lambda 参数: 表达式

拆开理解：

lambda item: item[1]

| 部分    | 含义                       |
| ------- | -------------------------- |
| lambda  | 定义匿名函数的关键字       |
| item    | 函数接收的参数             |
| :       | 分隔参数与表达式           |
| item[1] | 取出第二个元素，并自动返回 |

lambda 会自动返回表达式的计算结果，无需编写 return。

**再举几个简单的例子**

#### 数字乘以 2

普通函数：

```python
def double(x):
    return x * 2

print(double(5))  # 10
```

匿名函数：

```python
double = lambda x: x * 2

print(double(5))  # 10
```

#### 两个数字相加

普通函数：

```python
def add(a, b):
    return a + b

print(add(3, 5))  # 8
```

匿名函数：

```python
add = lambda a, b: a + b

print(add(3, 5))  # 8
```

#### 获取学生成绩

```python
get_score = lambda item: item[1]

print(get_score(("小林", 80)))  # 80
```

上面将匿名函数赋值给变量是为了方便理解。实际开发中，需要命名和重复使用的函数通常使用 def。

### 4. `import`、`from ... import ...` 与程序入口

```python
import os
from pathlib import Path

def main():
    print(Path("notes.txt").name)  # notes.txt
    print(os.path.exists("."))     # True

if __name__ == "__main__":
    main()
```

- 模块是一组可导入的功能。`import os` 导入模块，用 `os.path.exists` 调用其中的功能。`from pathlib import Path` 直接引入 `Path`，就不必写 `pathlib.Path`。`"."` 表示当前工作目录。
- `main` 是约定俗成的函数名，不会因为叫这个名字就自动执行。直接运行文件时，`__name__` 是 `"__main__"`，判断成立，才执行缩进的 `main()`。导入该文件时，顶层代码仍会执行，但这个分支不会进入。
- 文件第一行有时写 `#!/usr/bin/env python3`。在 macOS 或 Linux 上直接执行可执行脚本时，它告诉系统用哪个解释器；Python 本身把它视为注释。
- `import datetime as dt` 给模块取别名；`dt.datetime.now()` 里的第一个 `dt` 是模块，第二个 `datetime` 是其中的类。

### `__name__`

`__name__`是 Python 自动设置的一个特殊变量，表示当前模块的名称。

它的值取决于当前文件是如何运行的。

| 运行方式                  | __name__ 的值             |
| ------------------------- | ------------------------- |
| 直接运行 python3 demo.py  | `__main__`                |
| 其他文件执行 import demo  | `demo`                    |
| 其他文件执行 import utils | `utils`（在 utils.py 中） |

你不需要自己定义这个变量，Python 会自动赋值。

### `__main__`

`__main__`是一个具有特殊含义的字符串。

当你直接运行某个 Python 文件时，Python 会自动将该文件的 `__name__` 设置为 `__main__`。

假设创建一个文件 demo.py。

```python
print(__name__)
```

在终端执行：

python3 demo.py

输出：`__main__`

无论这个文件叫 demo.py、test.py，还是 bugly_upload.py，直接运行时，`__name__ `的值都是 "`__main__`"。

### 理解 if name == "main"

```python
if __name__ == "__main__":
    main()
```

拆开理解：

| 部分         | 含义                          |
| ------------ | ----------------------------- |
| `__name__`   | Python 自动设置的当前模块名称 |
| ==           | 判断两个值是否相等            |
| "`__main__`" | 表示程序入口模块的特殊字符串  |
| :            | 接下来是条件成立时执行的代码  |
| main()       | 调用之前定义的函数            |

翻译成中文就是：

> 如果当前文件是程序的运行入口，就调用 main() 函数。

#### 为什么需要这个判断？

通过两个 Python 文件来理解最直观。

假设有以下两个文件。

python_demo/
├── demo.py
└── test.py

##### 场景一：直接运行 demo.py

demo.py

```python
print("当前模块名称：", __name__)

def main():
    print("执行 main 函数")

if __name__ == "__main__":
    main()
```

在终端执行：

```sh
python3 demo.py
```

输出：

> 当前模块名称： `__main__`
> 执行 main 函数

此时条件判断相当于：

```python
if "__main__" == "__main__":
    main()
```

条件成立，因此执行 main()。

##### 场景二：通过其他文件导入 demo.py

test.py

```python
import demo

print("执行 test.py")
```

在终端执行：

```sh
python3 test.py
```

输出：

> 当前模块名称： demo
> 执行 test.py

此时 demo.py 中的条件判断相当于：

```python
if "demo" == "__main__":
    main()
```

条件不成立，因此跳过 main()。

注意，demo.py 最上面的 print() 仍然执行了，因为首次导入模块时，Python 会执行模块顶层的代码。

##### 场景三：导入之后主动调用函数

test.py

```python
import demo

demo.main()
```

输出：

> 当前模块名称： demo
> 执行 main 函数

虽然导入时没有自动调用 main()，但是可以根据需要手动调用。

#### 如果不写这个判断，会发生什么？

假设你编写了一个上传 Bugly 符号表的工具。

bugly_upload.py

```python
def upload():
    print("开始上传符号表")

def main():
    upload()

main()
```

另外一个文件想复用其中的函数。

test.py

```python
import bugly_upload
```

仅仅执行导入，就会输出：

> 开始上传符号表

因为 Python 在导入模块时执行了最下面的 main()。

为了避免意外触发上传操作，可以这样写：

```python
def upload():
    print("开始上传符号表")

def main():
    upload()

if __name__ == "__main__":
    main()
```

这样就可以安全地导入模块，再根据需要调用函数。

#### main() 是 Python 规定的函数名吗？

不是。

Python 中的 main 只是约定俗成的函数名称，你完全可以换成其他名称。

```python
def start():
    print("程序启动")

if __name__ == "__main__":
    start()
```

也可以不定义函数，直接执行代码。

```python
if __name__ == "__main__":
    print("程序启动")
```

两种写法都可以正常运行。

#### 最后记住这三个概念

| 写法         | 含义                            |
| ------------ | ------------------------------- |
| `__name__`   | Python 自动设置的变量           |
| "`__main__`" | Python 用于标识程序入口的字符串 |
| main()       | 程序员自己定义并调用的函数      |

以后看到：

```python
if __name__ == "__main__":
    main()
```

直接理解为一句话：

直接运行这个文件时启动程序，其他文件导入它时不自动启动程序。

<a id="quiz"></a>

## 自测：不运行，先说出每一行的结果

```python
names = ["小林", "小雨", "小安"]
points = {"小林": 0, "小雨": 8}

print(names[:-1])
print(points.get("小林", 10))
print(points.get("小林") or 10)
print("、".join(name for name in names if name in points))
```

最后一行比前面的生成器表达式多了一个 `if`。这是**筛选**：从 `names` 依次取名字，只保留在 `points` 中出现过的名字。

**对照答案：**

| 行 | 输出 | 为什么 |
| --- | --- | --- |
| 1 | `['小林', '小雨']` | 切片不包含最后一个位置 |
| 2 | `0` | 键存在，`get` 原样返回其值 |
| 3 | `10` | 取出的 0 是假值，`or` 选右侧 |
| 4 | `小林、小雨` | 先筛选名字，再用顿号连接 |

<a id="classes"></a>

## 类与对象：`class`、`self` 和类型提示

```python
from dataclasses import dataclass
from typing import Optional

@dataclass(frozen=True)
class Book:
    name: str
    author: Optional[str] = None

    def label(self):
        return self.name

book = Book('春天', '小林')
print(book.name, book.label())  # 春天 春天
```

`@dataclass(...)` 是**装饰器**，自动生成初始化、相等比较等方法。`frozen=True` 禁止普通赋值修改字段，例如 `book.name = '其他'` 会报错。

`self` 是当前对象；调用 `book.label()` 时，Python 自动将 `book` 传给 `self`。`name: str` 是类型提示，帮助阅读和检查，不会自动进行运行时类型校验。`Optional[str]` 表示允许字符串或 `None`，`= None` 才表示构造对象时可以省略该参数。参见 [数据类](https://docs.python.org/zh-cn/3/library/dataclasses.html)和[类型提示](https://docs.python.org/zh-cn/3/library/typing.html#typing.Optional)。

<a id="errors"></a>

## 异常与资源管理

### 1. `raise`、`try`、`except`、`finally`

```python
try:
    age = -1
    if age < 0:
        raise ValueError("年龄不能为负数")
    print("年龄有效")
except (ValueError, TypeError) as error:
    print(str(error))
finally:
    print("检查结束")
```

输出：

```text
年龄不能为负数
检查结束
```

`try` 里放可能出错的操作。`raise` 主动抛出异常，后面的“年龄有效”被跳过。`except` 捕获括号中任一种异常及其子类，`as error` 给异常对象起名。`finally` 负责收尾。

- `except FileExistsError:` 下若只有 `pass`，表示捕获“文件已存在”后不做额外处理。`pass` 本身只是一条空语句。
- `type(error) is ValueError` 只匹配精确类型；`isinstance(error, ValueError)` 也匹配子类。例如解码错误 `UnicodeDecodeError` 就属于 `ValueError` 的子类。不要直接输出可能包含隐私的异常原文。
- 导入 `sys` 后，`print("出错", file=sys.stderr)` 把消息写到标准错误流；`sys.exit(1)` 请求以非零状态退出，告诉调用方本次运行失败。

`finally` 在正常完成、遇到 `return` 或异常继续向外传递时都会执行，进程被强制结束时则不能依赖它。按 `Ctrl+C` 通常会产生 `KeyboardInterrupt`，它不属于普通的 `Exception`。

### 2. 自定义异常与 `raise ... from None`

```python
class UserError(Exception):
    """可展示给用户的错误。"""

def parse_number(text):
    try:
        return int(text)
    except ValueError:
        raise UserError('请输入整数') from None

try:
    print(parse_number('abc'))
except UserError as error:
    print(str(error))  # 请输入整数
finally:
    print('处理结束')  # 处理结束
```

`class UserError(Exception)` 表示继承内置的异常类。`from None` 不展示底层异常链，但仍会抛出新的异常。单独的 `raise` 会把当前捕获的异常继续抛出。

<a id="library"></a>

## 标准库选读：路径、环境变量、编码与文件操作

**语法**规定代码怎样写，例如 `for` 和 `if`。**标准库**是 Python 随附的工具，例如 `os` 管理系统相关操作，`pathlib` 处理文件路径。下面遇到哪个查哪个即可。

### 1. `Path`、`__file__` 与 `/` 拼路径

```python
from pathlib import Path

path = Path("books") / "story.txt"
print(path.name)         # story.txt
print(path.parent.name)  # books
```

`/` 在数字之间是除法，左边是 `Path` 时用来拼路径。遇到 `Path(__file__).resolve().parent` 可以按下面的顺序读：

1. `__file__` 是当前 Python 文件的路径，在交互式终端里直接输入时通常没有这个变量。
2. `Path(...)` 得到路径对象。`resolve()` 转成绝对路径，并解析软链接和 `..`。
3. `.parent` 是属性，表示上一级目录。再加一个 `.parent` 就再向上一级。`.as_uri()` 可以把绝对路径转换成 `file:` 地址。

`path.is_file()` 检查是否为普通文件；`path.stat().st_size` 先调用方法取得文件信息，再读取大小属性，单位是字节。`path.read_bytes()` 读取原始字节。下面是其他常见写法：

| 写法 | 用途 |
| --- | --- |
| `Path.home()`、`path.expanduser()` | 获取用户主目录、展开路径开头的 `~` |
| `path.stem`、`path.suffix` | 对 `story.txt` 分别得到 `"story"` 和 `".txt"` |
| `path.is_dir()`、`path.glob("*.txt")` | 判断目录、按文件名通配符查找。这里的 `*` 不是正则表达式 |
| `path.relative_to(base)` | 按路径组成部分计算相对路径，默认情况下，不在该基准路径下就抛出 `ValueError` |
| `path.lstat()` | 查看链接本身的信息，而不是像 `stat()` 默认那样跟随软链接 |
| `os.walk(folder)` | 逐层给出目录路径、子目录名列表和文件名列表，可用 `for current, dirs, files in ...` 解包 |
| `shutil.copy2()`、`shutil.copytree()` | 复制文件并尽量保留元数据、复制目录树 |

参见 [pathlib 路径操作](https://docs.python.org/zh-cn/3/library/pathlib.html)。

### 2. `os.environ.get(...) or 默认值`

环境变量是运行程序时由外部提供的名字和值。在 `import os` 后，可以像查字典一样读取 `os.environ`。例如 `os.environ.get("DEMO_COLOR") or "蓝色"`。用普通字典模拟，更容易看出两种写法有什么区别：

```python
colors = {"主色": ""}
print(repr(colors.get("主色", "蓝色")))  # ''
print(colors.get("主色") or "蓝色")      # 蓝色
print(colors.get("背景", "蓝色"))        # 蓝色
```

键“主色”存在，所以第一行保留空字符串；第二行的 `or` 发现空字符串是假值，就取右边的“蓝色”。

### 3. `str`、`bytes`、`encode()`、`decode()` 和 `hex()`

```python
text = "茶"
data = text.encode("utf-8")
print(len(text), len(data))   # 1 3
print(data.hex())             # e88cb6
print(data.decode("utf-8"))   # 茶
print(ord("A"))               # 65
```

`str` 表示文字，`bytes` 表示字节序列。编码把文字变成字节，解码则按指定编码把字节还原为文字。`ord` 得到单个字符的 Unicode 码点，`hex()` 在这里把每个字节显示成两位十六进制数。编码不是加密。

再把切片和循环用在字节上：

```python
data = "中😀".encode("utf-16-be")
for i in range(0, len(data), 2):
    print(data[i:i + 2].hex())
```

输出：

```text
4e2d
d83d
de00
```

`utf-16-be` 按高位字节在前的顺序编码。这里一共有 6 个字节，`i` 依次是 0、2、4。每轮切出两个字节，即一个 UTF-16 编码单元。“中”占一组，`😀` 占两组。如果某种文本格式要求写成 `\uXXXX`，可以用 `"\\u" + data[i:i + 2].hex()` 在每组前加上字面量 `\u`。

### 4. 临时文件、硬链接与替换

看到 `fd, temporary = tempfile.mkstemp(dir=folder)` 时，先认出它是第四节的**解包赋值**。`fd` 是已经打开的文件描述符（一个整数），`temporary` 是临时路径。两者有不同的收尾方式。

| 写法 | 作用 |
| --- | --- |
| `with os.fdopen(fd, "w", encoding="utf-8") as out:` | 把描述符交给文件对象，退出时关闭文件；关闭不等于删除 |
| `os.link(src, dst)` | 创建硬链接，两个名字指向同一份文件；目标名已存在时通常抛出 `FileExistsError`，适合只创建、不覆盖 |
| `os.replace(src, dst)` | 用已写好的文件替换目标，成功后原路径不再指向它。通常把临时文件放在目标目录，避免跨文件系统替换失败 |
| `os.unlink(path)` | 移除这个文件名；若还有硬链接，仍可通过其他名字访问内容 |

`mkstemp` 需要调用者负责关闭并清理。创建临时目录时，`mkdtemp()` 也需要自行清理；上文的 `TemporaryDirectory()` 则可以交给 `with` 清理。成功的原子替换针对单个路径，不保证多个文件同时更新。参见 [tempfile.mkstemp](https://docs.python.org/zh-cn/3/library/tempfile.html#tempfile.mkstemp) 和 [os 文件操作](https://docs.python.org/zh-cn/3/library/os.html#os.replace)。

### 5. 八进制 `0o700` 与权限

`0o` 是八进制前缀，第二个字符是小写字母 o。

- `os.umask(0o077)` 设置当前进程新建文件、目录时默认要去掉的权限，不修改已有文件。
- `path.mkdir(parents=True, exist_ok=True, mode=0o700)` 表示需要时创建父目录，允许目标目录已存在。`mode` 指定新建目标目录的权限，不重设已有目录。
- `path.chmod(0o700)` 直接改变已有目录的权限，只有所有者有读、写、进入权限。不要在不熟悉的目录上试验。

<a id="data"></a>

## 数据处理：JSON、日期和正则表达式

### 1. 用 `json` 在字典和文本之间转换

```python
import json

book = {"书名": "春天", "页数": 80}
text = json.dumps(book, ensure_ascii=False)
print(text)                      # {"书名": "春天", "页数": 80}
print(json.loads(text)["书名"])  # 春天
```

`dumps` 把对象转成 JSON 字符串，`loads` 把字符串转回 Python 对象。`ensure_ascii=False` 让中文直接显示，另加 `indent=2` 可分行缩进。`Path`、集合默认不能直接序列化，可以先转成字符串、列表。[JSON 文档](https://docs.python.org/zh-cn/3/library/json.html)

| 其他常见工具 | 用途 |
| --- | --- |
| `plistlib.load(source)` | 从以 `"rb"` 打开的文件读取 Apple 属性列表，常得到字典 |
| `zipfile.ZipFile(path)` | 用 `with` 打开 ZIP 或 JAR 归档。能读取结构不表示来源可靠 |
| `getpass.getpass()` | 在支持的终端中隐藏输入回显，程序仍能取得输入内容 |

### 2. `datetime` 与时区

```python
import datetime as dt

start = dt.datetime(2026, 1, 1, 8, 30, tzinfo=dt.timezone.utc)
east = dt.timezone(dt.timedelta(hours=8))
print(start.astimezone(east).strftime("%H:%M"))  # 16:30
print(start.replace(tzinfo=east).strftime("%H:%M"))  # 08:30
```

`strftime` 按格式输出时间。`astimezone` 换算的是**同一时刻**在另一个时区的钟表读数；`replace(tzinfo=...)` 直接换时区标记，钟表读数不变，通常就不是原来的时刻了。[日期与时间](https://docs.python.org/zh-cn/3/library/datetime.html#datetime.datetime.astimezone)

### 3. `re`：按规则匹配文字

```python
import re

match = re.fullmatch(r"(\d+)-(\d+)", "12-30")
if match is not None:
    print(match.group(1), match.group(2))  # 12 30

print(re.findall(r"\d+", "第 3 页，共 12 页"))  # ['3', '12']
```

`r"..."` 是原始字符串，适合把反斜杠留给正则引擎解释。`fullmatch` 要求整段符合规则，失败返回 `None`；圆括号捕获内容，`group(1)` 取第一组。`findall` 收集匹配结果。重复使用可先用 `re.compile` 编译规则，`re.I` 表示忽略大小写。

| 正则写法 | 含义 |
| --- | --- |
| `\d`、`\s`、`\.` | 数字、空白、字面上的点号 |
| `+`、`*`、`?` | 作为简单量词时，前一项至少一次、零次或多次、零次或一次 |
| `[0-9A-Fa-f-]`、`[^/]` | 匹配所列范围中的一个字符、匹配一个非斜杠字符 |
| `(?:...)`、`\b`、`$` | 不捕获内容的分组、单词边界、字符串末尾或末尾换行符之前 |

这些符号属于[正则表达式](https://docs.python.org/zh-cn/3/library/re.html)，不要把它们当成 Python 自身的运算符。

<a id="cli"></a>

## 命令行：读入参数和调用其他程序

### 1. `argparse`：把命令行选项变成 Python 属性

```python
import argparse

parser = argparse.ArgumentParser()
parser.add_argument("--verbose", action="store_true")
parser.add_argument("--book", action="append")
parser.add_argument("--page-size", type=int, default=20)
args = parser.parse_args(["--verbose", "--book", "春天", "--book", "秋天"])
print(args.verbose)    # True
print(args.book)       # ['春天', '秋天']
print(args.page_size)  # 20
```

示例传入列表模拟命令行，直接执行即可。`parse_args()` 不传参数或传 `None` 时读取当前进程的命令行参数。选项名称由程序自己定义，不是 Python 的关键字。

- `store_true` 表示开关，`append` 收集重复出现的值。`default` 在没有传入选项时提供默认值。
- `type=int` 将文字转换为整数。`type=Path` 只构造路径对象，不验证路径是否存在。
- 长选项名中的连字符默认在属性名中变成下划线。需要禁止两个选项同时使用时，用 `add_mutually_exclusive_group()` 建互斥组，再在组里添加选项。

### 2. `subprocess.run` 与 `Popen`：谁在等待？

```python
import subprocess
import sys

result = subprocess.run(
    [sys.executable, "-c", "print(6 * 7)"],
    capture_output=True, text=True, check=True, timeout=10
)
print(result.stdout.strip())  # 42
print(result.returncode)      # 0
```

`sys.executable` 是当前 Python 解释器的路径。列表里的每一项是独立参数：这里让另一个 Python 进程执行固定的算式。默认不经 Shell 解析，不需要手工给含空格的路径再包一层引号。

- `run` 启动后等待结束，适合只关心最终结果的操作。`capture_output=True` 收集输出，`text=True` 按文本读取，`check=True` 遇到非零退出码会抛出异常。`timeout` 以秒为单位，`cwd` 指定工作目录。
- `Popen` 启动后就返回进程对象，适合需要在运行过程中处理输出的任务。下表中 `p` 代表该对象。

| 写法 | 用途 |
| --- | --- |
| `stdout=subprocess.PIPE`、`stderr=subprocess.STDOUT` | 通过管道读取标准输出，把标准错误合并进去 |
| `encoding="utf-8", errors="replace"` | 解码时以替代字符处理无法解码的字节 |
| `p.poll()`、`p.returncode` | 前者查询是否结束；尚未检测到退出时返回码为 `None` |
| `p.wait()`、`p.communicate()` | 前者等到结束并返回退出码；使用管道收集有限输出时，后者可边读边等，避免只等待却不读导致管道写满 |
| `p.terminate()`、`p.kill()` | 请求终止进程；必要时强制结束。具体行为与操作系统有关 |

`print(..., end="")` 不自动换行，`flush=True` 要求及时刷新缓冲。若入口写成 `raise SystemExit(main())`，`main()` 返回的整数就成为退出码。0 通常表示进程正常结束，业务结果还需要单独核实。参见 [argparse](https://docs.python.org/zh-cn/3/library/argparse.html) 和 [subprocess](https://docs.python.org/zh-cn/3/library/subprocess.html)。

读新的 Python 文件时，先找 `if __name__ == "__main__":` 下调用了什么，再跳到对应的 `def`。

想继续练习，可以查阅 Python 官方教程的[字符串与切片](https://docs.python.org/zh-cn/3/tutorial/introduction.html)、[分支、循环与函数](https://docs.python.org/zh-cn/3/tutorial/controlflow.html)、[数据结构](https://docs.python.org/zh-cn/3/tutorial/datastructures.html)、[模块](https://docs.python.org/zh-cn/3/tutorial/modules.html)和[异常处理](https://docs.python.org/zh-cn/3/tutorial/errors.html)。
