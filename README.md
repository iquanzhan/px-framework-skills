# px-framework-skills

> 为 AI 编码助手提供的 **px-framework 公共框架开发规范技能资产**。把这份仓库挂载到你的 AI 编码工具后，AI 生成的代码会天然遵循项目结构、命名、接口分层、异常处理、组件用法等团队约定。
---

## 工作机制

当你在 AI 编码工具中接入本仓库后：

1. AI 启动或进入"涉及 px-framework 的任务"时，**自动加载** `skills/SKILL.md`，获取项目结构、命名、接口分层、异常处理、协作流程等六大规范。
2. 当你的需求触发某个具体能力（比如"要写一个 Redis 缓存"、"要加分布式事务"），AI 按 `SKILL.md` 第七章的**组件使用索引**识别到对应的 `px-*-spring-boot-starter`，再**按需加载** `skills/modules/` 下对应的详细文档，获取完整配置项、API 和高级用法。
3. AI 在生成代码前会交叉确认：依赖不带版本号、包路径符合 `com.zdpx.project.{module}` 规范、Entity 继承 `BaseEntity`、Controller 分层、异常使用 `CodeMsg`/`GlobalException` 等约束。

这种"**主规范 + 按需深潜**"的分层结构，避免把所有细节一次性塞进上下文，又确保 AI 在该查时一定能查到。

---

## 接入方式

```shell
npx skills add https://github.com/iquanzhan/px-framework-skills.git
```


## 典型使用流程

当 AI 接到一个 "在 px-framework 项目上写需求" 的任务时，期望的处理链路：

1. **识别领域** —— 看到 Java 业务代码、pom.xml、bootstrap.yml、`com.zdpx.project.*` 包 → 触发本 skill。
2. **加载主规范** —— 读取 `skills/SKILL.md`，建立项目结构 / 命名 / 分层 / 异常 / 协作的全局认知。
3. **需求 → 组件映射** —— 根据用户需求（如"加 Redis 缓存"），在 §7.1 对照表找到 `px-redis-spring-boot-starter`。
4. **按需深潜** —— 只在涉及到的组件上加载 `skills/modules/px-redis-spring-boot-starter.md`，避免上下文爆炸。
5. **核对关键提醒** —— 查看 `SKILL.md §7.3` 的组件关键提醒（如 Redis Key 不手动加前缀、分布式锁用 `executeWithLock`）。
6. **生成代码** —— 依赖不写 `<version>`、包路径、Entity 基类、Controller 分层、Javadoc 模板一次到位。
7. **自检** —— 确认未触碰框架保留区、未违反 1~6 章规范、Nacos 相关配置是否需要补充。

这是**强制工作流**，不是建议。跳过 §7.1 就等于让 AI 凭直觉写框架调用，大概率踩坑。

---

## 内容一览

### 主规范：`skills/SKILL.md`

| 章节 | 内容概要 |
| --- | --- |
| §1 项目结构规范 | 父子 Maven 工程、`spring.application.name` 唯一性、包名 `com.zdpx.project.{module}`、模块目录结构模板 |
| §2 命名与代码规范 | 类 / 方法 / 变量命名、Lombok 使用、强制 Javadoc 类头模板 |
| §3 接口层规范 | `ControllerApi` + `Controller` 双层拆分、`Result` / `PageResult` 统一返回、异常用 `GlobalException` + `CodeMsg` |
| §4 数据层规范 | `BaseEntity` / `BaseSearch`、MyBatis Plus 用法、逻辑删除、乐观锁 |
| §5 配置与基础设施规范 | bootstrap.yml、Nacos、Redis、Seata、数据源配置边界 |
| §6 团队协作规范 | Git / PDM / 注释 / PR 流程 |
| §7 组件使用索引 | 15 个 `px-*` 组件的场景对照表 + 通用流程 + 关键提醒 |

### 组件库：`skills/modules/`

下面 15 个组件按需加载，AI 只在命中对应场景时才读取：

| 组件（artifactId） | 关键能力 | 详细文档 |
| --- | --- | --- |
| `px-common-core` | `Result` / `PageResult` / `CodeMsg` / `GlobalException` / `BaseEntity` 等核心类 | [modules/px-common-core.md](skills/modules/px-common-core.md) |
| `px-database-spring-boot-starter` | MyBatis Plus、Druid、逻辑删除、乐观锁、`BaseSearch` 分页 | [modules/px-database-spring-boot-starter.md](skills/modules/px-database-spring-boot-starter.md) |
| `px-security-spring-boot-starter` | 5 种安全注解、`LoginUser`、`SecurityContextHolder` | [modules/px-security-spring-boot-starter.md](skills/modules/px-security-spring-boot-starter.md) |
| `px-log-spring-boot-starter` | `@OperateLog`、自定义 `OperateLogFrameworkService` | [modules/px-log-spring-boot-starter.md](skills/modules/px-log-spring-boot-starter.md) |
| `px-fastjson-spring-boot-starter` | `@DecimalFormat`、null 自动替换 | [modules/px-fastjson-spring-boot-starter.md](skills/modules/px-fastjson-spring-boot-starter.md) |
| `px-swagger-spring-boot-starter` | Knife4j、`@Tag` / `@Operation` 规范 | [modules/px-swagger-spring-boot-starter.md](skills/modules/px-swagger-spring-boot-starter.md) |
| `px-redis-spring-boot-starter` | `RedisService`、`RedisLockService`、Key 前缀机制 | [modules/px-redis-spring-boot-starter.md](skills/modules/px-redis-spring-boot-starter.md) |
| `px-openfeign-spring-boot-starter` | Token 自动透传、`@DisGlobalExceptionHandle`、多线程传播 | [modules/px-openfeign-spring-boot-starter.md](skills/modules/px-openfeign-spring-boot-starter.md) |
| `px-data-permission-spring-boot-starter` | `@DataPermission`、`DeptDataPermissionRuleCustomizer` | [modules/px-data-permission-spring-boot-starter.md](skills/modules/px-data-permission-spring-boot-starter.md) |
| `px-seata-spring-boot-starter` | `@GlobalTransactional`、AT 模式、`undo_log` 要求 | [modules/px-seata-spring-boot-starter.md](skills/modules/px-seata-spring-boot-starter.md) |
| `px-websocket-spring-boot-starter` | `WebSocketMessageSender`、`WebSocketMessageListener` | [modules/px-websocket-spring-boot-starter.md](skills/modules/px-websocket-spring-boot-starter.md) |
| `px-job-spring-boot-starter` | `JobHandler`、`SchedulerManager` | [modules/px-job-spring-boot-starter.md](skills/modules/px-job-spring-boot-starter.md) |
| `px-report-spring-boot-starter` | `WordUtil`、`WordPdfUtil`、FreeMarker 模板 | [modules/px-report-spring-boot-starter.md](skills/modules/px-report-spring-boot-starter.md) |
| `px-nacos-spring-boot-starter` | bootstrap 模板、nacos-common.yml 结构 | [modules/px-nacos-spring-boot-starter.md](skills/modules/px-nacos-spring-boot-starter.md) |
| `px-banner-spring-boot-starter` | 启动横幅，打印应用名 / Swagger 地址 | [modules/px-banner-spring-boot-starter.md](skills/modules/px-banner-spring-boot-starter.md) |

---

## 设计原则

- **规范先于产能**：宁可花 30 秒查 §7.1 对照表，也不要让 AI 凭记忆生成框架用法。
- **按需加载**：15 个 modules 文档共数十万字，一次性塞进上下文必然爆炸。主 `SKILL.md` 负责索引，modules 按命中场景才读。
- **敬畏保留区**：`com.zdpx.pxframework.core.trust.*` 永远不进 AI 的生成范围。遇到该包报错一律交给人。
- **规范随 px-framework 版本演进**：本仓库的版本号应当与所消费的 `px-framework` 主版本保持关联，避免过期配置误导 AI。
- **证据优先**：每个"关键提醒"（§7.3）都来自真实踩坑案例，不是拍脑袋约定。

---

## 贡献指南

新增 / 修改 skill 或 module 时：

1. **主规范改动**（`skills/SKILL.md`）—— 仅当某项约定在多个模块中普适时才上升为主规范；保持 §1~§6 的六大章结构不增改，新增内容尽量归入已有章节。
2. **组件文档改动**（`skills/modules/px-*.md`）—— 一个组件一个文件，文件名与 artifactId 一致。文档结构建议：**模块职责 → 引入依赖 → 核心类 / API → 配置项 → 典型用法示例 → 关键提醒 / 踩坑**。
3. **新增组件** —— 先在 `skills/SKILL.md` §7.1 对照表加一行（需求场景 / artifactId / 关键能力 / 详细文档链接），再在 `skills/modules/` 下新建 `.md`；如有关键踩坑点，同步加入 §7.3。

4. **提交 PR** —— 标题写清改动的组件或规范章节，描述里说明"是否会影响已存在业务代码"。

---