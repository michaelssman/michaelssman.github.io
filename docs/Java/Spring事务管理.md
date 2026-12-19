# Spring 事务管理：两次写入怎样一起成功

注册要写入账号，再关联默认角色。如果第二条语句失败，用户就可能有账号却没有应有的权限。**事务（Transaction）把一组数据库操作作为一个整体：提交才保存结果，回滚则撤销这组尚未提交的修改。** 先读[数据库事务基础](../数据库/事务Transaction.md)，再看 Java 如何划定这组操作。

## 1. 应该把事务放在哪里

以注册为例，先画出要一起成功的两次写入：

```text
Controller 接收请求 → 调用 Spring 管理的 Service
                          ↓ 事务开始
                    插入账号 → 关联默认角色
                          ├─ 都成功 → 提交 → 返回结果
                          └─ 抛出运行时异常 → 回滚 → 将异常交给上层
```

在 [Service 业务层](Java分层/Service业务层.md)的入口方法上加 `@Transactional`。本例中 Spring 通过代理（调用真正对象前后加一层处理的对象）开启或加入事务，两个数据库操作使用同一个事务管理器和数据源。不要给每条 SQL（Structured Query Language，结构化查询语言）各开一次独立事务。

**数据库提交不保证客户端收到响应**。提交后如果网络断开，参考[接口幂等性与并发控制](接口幂等性与并发控制.md)，不要把超时直接当作未执行。

## 2. 动手验证：第二步失败时查第一张表

在本机新建空目录 `tx-lab`，以下路径相对它。安装 JDK（Java Development Kit，Java 开发工具包）17 和 Maven 3.9，运行 `mvn -v` 确认 Maven 使用这个 JDK。示例固定 Spring Boot 4.1.4 便于复现。H2 是在测试进程内运行的内存数据库，无须安装 MySQL，也不用配置服务器账号。

**第一步：创建 `pom.xml`。** JDBC（Java Database Connectivity）是 Java 操作关系数据库的标准接口；Starter 提供数据库访问和事务所需的组件。

```xml
<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>
  <parent>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-parent</artifactId>
    <version>4.1.4</version>
    <relativePath/>
  </parent>
  <groupId>learn</groupId>
  <artifactId>tx-lab</artifactId>
  <version>1.0</version>
  <dependencies>
    <dependency>
      <groupId>org.springframework.boot</groupId>
      <artifactId>spring-boot-starter-jdbc</artifactId>
    </dependency>
    <dependency>
      <groupId>com.h2database</groupId>
      <artifactId>h2</artifactId>
      <scope>test</scope>
    </dependency>
    <dependency>
      <groupId>org.springframework.boot</groupId>
      <artifactId>spring-boot-starter-test</artifactId>
      <scope>test</scope>
    </dependency>
  </dependencies>
</project>
```

**第二步：创建 `src/test/java/learn/TxTest.java`。** JUnit 是 Java 测试框架。测试方法本身不加事务，保证它查询的是业务方法结束后的结果。

```java
package learn;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.autoconfigure.EnableAutoConfiguration;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.*;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest(classes = TxTest.Config.class,
    properties = "spring.datasource.url=jdbc:h2:mem:txlab;DB_CLOSE_DELAY=-1")
class TxTest {
    @Configuration
    @EnableAutoConfiguration
    static class Config {
        @Bean
        Registration registration(JdbcTemplate db) {
            return new Registration(db);
        }
    }

    static class Registration {
        private final JdbcTemplate db;
        Registration(JdbcTemplate db) { this.db = db; }

        @Transactional
        public void register(int id, boolean fail) {
            db.update("insert into accounts(id) values (?)", id);
            // 人为让第二步出错，观察第一步有没有被撤销。
            if (fail) throw new IllegalStateException("角色不可用");
            db.update("insert into memberships(account_id) values (?)", id);
        }
    }

    @Autowired Registration service;
    @Autowired JdbcTemplate db;

    @Test void registrationIsAtomic() {
        db.execute("create table accounts(id int primary key)");
        db.execute("create table memberships(account_id int primary key)");
        assertThrows(IllegalStateException.class, () -> service.register(1, true));
        assertEquals(0, db.queryForObject("select count(*) from accounts", Integer.class));

        // 第一次已经回滚，相同主键可以再次使用。
        service.register(1, false);
        assertEquals(1, db.queryForObject("select count(*) from accounts", Integer.class));
        assertEquals(1, db.queryForObject("select count(*) from memberships", Integer.class));
    }
}
```

**第三步：在 `tx-lab` 运行。**

```bash
mvn -Dtest=TxTest test
```

确认 `Tests run: 1`、失败和错误均为 0，并看到 `BUILD SUCCESS`。把练习中 `register` 上的注解暂时去掉再跑，第一张表的记录数会从期望的 0 变成 1。恢复注解再验证。若测试没被发现，检查文件路径、类名与 `@Test` 的导入。

## 3. 三个容易误解的地方

| 问题 | 怎样判断 |
| --- | --- |
| 加了注解却没回滚 | 默认代理模式下，自己 `new` 的对象、同一对象里的 `this.register(...)` 都不经过这个事务代理。先确认调用从哪里进入。 |
| 抛异常是否一定回滚 | 默认规则下，未处理的 `RuntimeException` 和 `Error` 触发回滚。受检异常按需用 `rollbackFor` 指定。捕获异常后正常返回，代理不一定知道业务失败。 |
| 请求失败时能否保留部分结果 | 例如识别到无效会话后，要保留撤销记录。可为特定业务异常配置 `noRollbackFor`，但它影响整个当前事务，不能只保留其中一行，也不能解除已有的回滚标记。需要独立提交的数据应单独设计事务边界。 |

## 4. 事务不等于自动解决并发

隔离级别决定并发事务怎样看到彼此的修改。比如 `READ_COMMITTED`（读已提交）不读其他事务尚未提交的值，但同一事务两次普通查询可能读到不同结果。两个请求都先看到“还没注册”时，还需要手机号唯一约束处理竞争。

对已有行，可以在同一事务中用 `SELECT ... FOR UPDATE` 锁定并重新检查，或在 `UPDATE` 中带上期望版本，检查影响行数。不要拿着数据库锁等待不确定的第三方网络响应。先用真实目标数据库做双连接验证，H2 的单线程测试不能证明 MySQL 锁行为。

参考：[Spring 注解与代理](https://docs.spring.io/spring-framework/reference/data-access/transaction/declarative/annotations.html)、[回滚规则](https://docs.spring.io/spring-framework/reference/data-access/transaction/declarative/rolling-back.html)、[MySQL 锁定读](https://dev.mysql.com/doc/refman/8.4/en/innodb-locking-reads.html)。
