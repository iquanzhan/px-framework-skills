# px-database-auto-fill-spring-boot-starter 开发者指南

> **适用基线**：px-framework `1.1.0-spring-boot3`。
> **职责**：在 `test` profile 下探测空库，并依次执行 classpath 中的结构与初始化数据脚本。

## 一、适用边界

该组件只用于测试环境快速建立空库：

- 只在存在 `DataSource`、显式配置 `px.database.autofill.enabled=true` 且激活 `test` profile 时创建 `AutoFillWatch`。
- 数据库只要存在任意 TABLE 就跳过全部初始化。
- 只执行两份 SQL 脚本，不记录版本，不支持增量升级、回滚、重试或多数据源编排。
- 不能替代正式数据库变更管理，也不应通过修改 profile 条件用于生产环境。

## 二、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-database-auto-fill-spring-boot-starter</artifactId>
</dependency>
```

## 三、配置与脚本

```yaml
px:
  database:
    autofill:
      enabled: true
      table-structure-path: sql/structure.sql
      table-data-path: sql/data.sql
```

默认路径分别为 `sql/structure.sql` 与 `sql/data.sql`，但自动配置要求 `enabled` 属性显式为 true。资源不存在时该文件被跳过。

```text
src/main/resources/
└── sql/
    ├── structure.sql
    └── data.sql
```

执行顺序固定为结构脚本后数据脚本。组件通过数据库元数据判断是否存在表，因此目标 schema、连接用户和默认 schema 必须配置正确。

## 四、SQL 约束

- 脚本方言必须匹配当前测试数据源，不把 MySQL SQL 直接用于 DM 或 SQLite。
- 该组件使用的是单路径结构/数据脚本；若项目维护 MySQL、DM、SQLite 三套脚本，由环境配置选择正确资源，三方业务结构与初始化数据仍需同步。
- 初始化数据使用稳定主键并保持可复现；不要写入真实凭据或生产数据。
- SQL 执行异常会中断启动并抛出运行时异常；组件不负责补偿已执行语句。

## 五、检查清单

- [ ] 仅测试环境引入并激活，`spring.profiles.active` 包含 `test`
- [ ] 显式设置 `px.database.autofill.enabled=true`
- [ ] 数据源连接到预期空 schema，不会误判其他 schema 的表
- [ ] 结构与数据脚本均存在，执行顺序和方言正确
- [ ] MySQL、DM、SQLite 对应脚本的业务语义保持一致
- [ ] 未将该组件当作生产数据库版本管理工具