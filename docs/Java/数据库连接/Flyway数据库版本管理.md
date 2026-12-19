# Flyway 数据库版本管理

今天建了一张图书表，明天需要增加库存字段。自己的电脑可以手动改表，测试机和服务器怎么办？**Flyway 把每次数据库结构变更写成带版本的迁移文件，并在目标库记录执行历史。** 代码和迁移一起交付，不靠记忆补操作。

## 1. 启动时发生了什么

```text
应用连接目标库 → 找到迁移文件和历史记录 → 校验已执行版本
                                    ├─ 不一致：停止，检查原因
                                    └─ 一致：按版本执行待处理迁移 → 记录结果
```

- `V1__create_book.sql`：`V` 表示版本化迁移，`1` 是版本号，接着是**两个下划线**和说明。SQL（Structured Query Language）是操作数据库的语言。每个版本只能对应一份迁移。
- `V2__add_stock.sql`：在已有表上增加字段，不再创建一次整张表。
- `flyway_schema_history` 是默认历史表。它记录版本、脚本、执行结果等，SQL 文件的校验和用于发现内容变化。它不是数据库备份，校验通过也不代表没人手工修改过表结构。

## 2. 动手：从建表到第二次执行

在本机创建独立空目录 `flyway-lab`。用 `mvn -v` 确认 Maven 3.9 和 JDK（Java Development Kit，Java 开发工具包）17。这里用 Spring Boot 4.1.4 管理依赖，用 H2 内存数据库测试，不接触已有库。

**第一步：创建 `pom.xml`。** JDBC（Java Database Connectivity）提供数据库连接，Flyway Starter 负责在应用启动时触发迁移。以下文件路径都相对 `flyway-lab`。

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
  <artifactId>flyway-lab</artifactId>
  <version>1.0</version>
  <dependencies>
    <dependency>
      <groupId>org.springframework.boot</groupId>
      <artifactId>spring-boot-starter-jdbc</artifactId>
    </dependency>
    <dependency>
      <groupId>org.springframework.boot</groupId>
      <artifactId>spring-boot-starter-flyway</artifactId>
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

**第二步：创建两份脚本。** 练习文件放在测试资源目录，Maven 会将其复制到测试类路径的 `db/migration`。真正随应用打包的脚本放在 `src/main/resources/db/migration/`，不要在两个位置放相同版本。

`src/test/resources/db/migration/V1__create_book.sql`：

```sql
CREATE TABLE book (
    id INT PRIMARY KEY,
    title VARCHAR(80) NOT NULL
);
INSERT INTO book (id, title) VALUES (1, 'Java');
```

`src/test/resources/db/migration/V2__add_stock.sql`：

```sql
ALTER TABLE book ADD COLUMN stock INT DEFAULT 0 NOT NULL;
```

**第三步：创建 `src/test/java/learn/FlywayTest.java`。**

```java
package learn;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.autoconfigure.EnableAutoConfiguration;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Configuration;
import org.springframework.jdbc.core.JdbcTemplate;
import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest(classes = FlywayTest.Config.class,
    properties = "spring.datasource.url=jdbc:h2:mem:books;DB_CLOSE_DELAY=-1")
class FlywayTest {
    @Configuration
    @EnableAutoConfiguration
    static class Config {}

    @Autowired Flyway flyway;
    @Autowired JdbcTemplate db;

    @Test void migrateTwice() {
        // 启动时自动执行 V1、V2，原书保留并获得库存默认值。
        assertEquals("2", flyway.info().current().getVersion().toString());
        assertEquals(0, db.queryForObject("select stock from book where id=1", Integer.class));
        flyway.validate();
        // 在同一数据库再次执行，不能重复建表或插入。
        assertEquals(0, flyway.migrate().migrationsExecuted);
        assertEquals(1, db.queryForObject("select count(*) from book", Integer.class));
    }
}
```

**第四步：在练习根目录运行。**

```bash
mvn -Dtest=FlywayTest test
```

期望 `Tests run: 1` 且 `BUILD SUCCESS`。进程退出后内存库消失，所以用同一次测试里的第二次 `migrate()` 验证不会重跑。再练一步：新增同目录的 `V3__set_stock.sql`，写入 `UPDATE book SET stock=5 WHERE id=1;`，把断言的当前版本和库存改为 `"3"` 和 `5`，再运行一次。

## 3. 出错时先查哪一步

| 现象 | 检查与处理 |
| --- | --- |
| 找不到表 | 查看文件名的双下划线、目录、实际连接的库和迁移日志；不要手工建表让测试通过。 |
| 版本重复或校验和不一致 | 比对部署包、版本库和目标库历史。恢复已执行脚本的原始内容，通过新版本修正，不用 `repair` 掩盖差异。 |
| 已有业务表却没有历史表 | 先确认连对库，核实已有结构、备份和基线方案。不要自动把未知数据库标为已迁移。 |
| 回退应用仍报错 | 旧程序可能不认识新结构。回退应用包不会撤销数据库变化，须事先演练兼容变更、修复迁移或备份恢复。 |

接入 MySQL 时，另加数据库驱动和 `org.flywaydb:flyway-mysql`，在隔离的真实 MySQL 库上验证空库初始化与已有数据升级。不要让 `schema.sql` 和 Flyway 同时建同一批表。多个服务独立管理数据库时，分别确认数据源、迁移目录和历史表归属。

参考：[Spring Boot 启动迁移](https://docs.spring.io/spring-boot/how-to/data-initialization.html)、[Flyway 版本化迁移](https://documentation.red-gate.com/flyway/flyway-concepts/migrations/versioned-migrations)、[校验规则](https://documentation.red-gate.com/flyway/reference/commands/validate)。
