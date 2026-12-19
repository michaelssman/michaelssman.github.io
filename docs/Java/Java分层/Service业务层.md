# service业务层

Service 是业务层。Controller 负责接收请求、返回响应；Service 决定能不能做、先做什么以及哪些数据必须一起提交；Mapper 负责读写数据库。只有一条查询时不必把它设计得很复杂。

下面接着图书查询演示接口与实现分离。假设已有 `BookMapper`，其 `selectAllBooks()` 返回 `List<Book>`，图书类在 `com.hh.model`。这是分层片段，完整可运行的例子见 [Mapper 查询练习](Mapper数据库连接层.md)。

## 接口类

```java
package com.hh.service;

import com.hh.model.Book;
import java.util.List;

public interface BookService {
    List<Book> findAllBooks();
}
```

## 实现类

在 `com.hh.service.impl` 包下创建 `BookServiceImpl`。只有一个构造方法时，Spring 可以直接通过它注入依赖。

```java
package com.hh.service.impl;

import com.hh.mapper.BookMapper;
import com.hh.service.BookService;
import org.springframework.stereotype.Service;

import com.hh.model.Book;
import java.util.List;

@Service // 放在 Spring 扫描范围内，交给容器管理
public class BookServiceImpl implements BookService {
    private final BookMapper bookMapper;

    public BookServiceImpl(BookMapper bookMapper) {
        this.bookMapper = bookMapper;
    }

    @Override
    public List<Book> findAllBooks() {
        return bookMapper.selectAllBooks();
    }
}
```

只有一个简单实现时，也可以直接用一个 `@Service` 类，不强制再配一个同名接口。需要替换不同实现或明确定义调用契约时，再考虑接口。

## 从查书到借书：业务编排

读者提交借书申请时，Service 要做决定，不能让 Controller 依次调用两个 Mapper 各自完成写入。

1. **事务前**：核对读者身份。如果需要从外部图书馆获取资格，先限定等待时间；不要让数据库连接在等待网络时一直被占用。
2. **事务内**：重新检查可变的库存与版本，扣减库存、创建借阅记录、保存操作回执。任一步失败都不应留下半次借阅。外部结果可能过期，必须明确它的有效条件。
3. **提交后**：返回借阅编号。通知失败不等于借阅失败；重要通知可以在事务里先记录待发送任务，由后台投递，接收方处理重复消息。

动手练习：[让第二次写入失败，观察第一次是否回滚](../Spring事务管理.md) → [模拟成功响应丢失，再次提交](../接口幂等性与并发控制.md) → [上游返回错误时如何处理](../第三方接口调用与容错.md)。
