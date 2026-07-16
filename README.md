# px-framework-skills

面向 AI 编码助手的 px-framework 开发规范与组件使用参考。

## 适用范围

| 项目 | 基线 |
| --- | --- |
| px-framework | `1.1.0-spring-boot3` |
| Java | JDK 17 及以上，默认保持 Java 17 release |
| Spring Boot | 3.4.4 |
| Validation / Servlet | Jakarta API |
| 接口文档 | OpenAPI 3 / Knife4j |
| 测试 | JUnit Jupiter |

本 Skill 仅描述上述当前技术栈下的开发方式。

## 信息结构

```text
SKILL.md                 任务入口与路由
├── specs/               开发规范分卷（按任务加载）
│   ├── project-structure.md
│   ├── naming-and-code.md
│   ├── web-layer.md
│   ├── data-layer.md
│   ├── infrastructure.md
│   └── team-collaboration.md
├── modules/             组件 API、配置、示例与边界（按组件加载）
└── references/          Skill 维护覆盖矩阵，不参与普通开发加载
```

`SKILL.md` 不复制完整规则。AI 先识别任务场景，再加载所有命中的规范分卷；涉及具体组件时才加载对应组件文档，避免无关内容占用上下文。

## 开发规范

| 分卷 | 加载场景 |
| --- | --- |
| [`specs/project-structure.md`](specs/project-structure.md) | Maven、POM、启动类、API 模块、公共 starter |
| [`specs/naming-and-code.md`](specs/naming-and-code.md) | 命名、对象分层、异常、事务、状态机、转换、可读性 |
| [`specs/web-layer.md`](specs/web-layer.md) | Controller、OpenAPI 3、鉴权、校验、Feign、Fallback |
| [`specs/data-layer.md`](specs/data-layer.md) | Entity、Mapper、Service、MyBatis-Plus、DDL、三方 SQL |
| [`specs/infrastructure.md`](specs/infrastructure.md) | bootstrap、Nacos、数据源、Redis、Seata、Actuator、安全配置 |
| [`specs/team-collaboration.md`](specs/team-collaboration.md) | Javadoc、JUnit Jupiter、提交与交付检查 |

## 组件参考

当前共 17 份组件文档：

- 核心与数据：[`px-common-core`](modules/px-common-core.md)、[`px-database`](modules/px-database-spring-boot-starter.md)、[`px-database-auto-fill`](modules/px-database-auto-fill-spring-boot-starter.md)
- 接口与安全：[`px-security`](modules/px-security-spring-boot-starter.md)、[`px-openfeign`](modules/px-openfeign-spring-boot-starter.md)、[`px-swagger`](modules/px-swagger-spring-boot-starter.md)、[`px-api-file`](modules/px-api-file.md)
- 数据与一致性：[`px-redis`](modules/px-redis-spring-boot-starter.md)、[`px-data-permission`](modules/px-data-permission-spring-boot-starter.md)、[`px-seata`](modules/px-seata-spring-boot-starter.md)
- 通用能力：[`px-log`](modules/px-log-spring-boot-starter.md)、[`px-fastjson`](modules/px-fastjson-spring-boot-starter.md)、[`px-websocket`](modules/px-websocket-spring-boot-starter.md)、[`px-job`](modules/px-job-spring-boot-starter.md)、[`px-report`](modules/px-report-spring-boot-starter.md)、[`px-nacos`](modules/px-nacos-spring-boot-starter.md)、[`px-banner`](modules/px-banner-spring-boot-starter.md)

完整场景路由与关键门禁见 [`SKILL.md`](SKILL.md)。

## 典型使用

- 新增分页 CRUD：加载项目结构、命名、接口层、数据层规范；涉及数据权限时再加载 `px-data-permission`。
- 新增公共 starter：加载项目结构、命名与交付规范；再按依赖组件加载对应文档。
- 接入审计日志：加载接口层与命名规范，再加载 `px-log`；`@OperateLog` 用于 Controller，`@AuditLog` 用于 Service。
- 调整表结构：加载数据层与交付规范，同步维护 MySQL、DM、SQLite 脚本。

## 接入方式

```shell
npx skills add https://github.com/iquanzhan/px-framework-skills.git
```

## 维护规则

1. `SKILL.md` 只维护任务路由与严重误用门禁。
2. 编码规则写入职责匹配的 `specs/*.md`，并同步该分卷检查清单。
3. 一个 artifact 对应一份 `modules/*.md`；同一 artifact 的多项能力共置，例如操作日志与数据审计。
4. 类名、签名、配置前缀和默认值修改前，先核对 `1.1.0-spring-boot3` 当前源码。
5. 规范与源码覆盖情况见 [`references/source-coverage.md`](references/source-coverage.md)。
