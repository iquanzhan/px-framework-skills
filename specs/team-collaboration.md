# 团队协作规范

> **所属**：px-framework 开发规范分卷（对应原 `SKILL.md` 第六章）
> **加载时机**：Git commit、编写类头注释、新人入门流程
> **相关分卷**：[项目结构](./project-structure.md) · [命名与代码](./naming-and-code.md) · [接口层](./web-layer.md) · [数据层](./data-layer.md) · [配置基础设施](./infrastructure.md)

---

## 6.1 Git Commit 规范

提交时使用 IDEA **Git Commit Template** 插件，按类型填写提交信息：

| 类型 | 含义 |
| --- | --- |
| `feat` | 新增功能 |
| `fix` | 修复 Bug |
| `docs` | 文档/注释变更 |
| `style` | 代码格式（不影响逻辑） |
| `refactor` | 重构（既不修复 Bug 也不新增功能） |
| `perf` | 性能优化 |
| `test` | 测试相关 |
| `chore` | 依赖/脚手架配置变更 |
| `revert` | 撤销提交 |
| `ci` | 持续集成配置 |

- **小粒度提交**：完成一个完整小功能并自测通过后立即提交，禁止积攒大批代码一次性提交
- **禁止未经验证直接提交**
- 提交前勾选 IDEA 的 Reformat Code 选项，保持代码格式一致

## 6.2 Java 类型注释

公开类型使用标准 Javadoc 描述职责、边界或关键约束；作者和日期由 Git 历史记录，不写固定个人信息或容易过期的时间。

```java
/**
 * 管理用户资料的查询与变更。
 *
 * <p>写操作统一校验用户权限，持久化细节由 Service 封装。</p>
 */
public class UserProfileController {
}
```

注释应解释代码无法直接表达的职责或约束，不复述类名、方法名和实现步骤。

## 6.3 测试与交付检查

- 新增测试使用 JUnit Jupiter；公共 starter 至少验证配置绑定、条件装配和核心扩展点，业务代码优先验证状态流转与失败语义。
- 是否执行 Maven、启动服务或依赖安装以用户授权和项目规则为准；未执行时明确说明未验证项，不用推测代替结果。
- 提交前确认代码已格式化、import 已清理，无调试代码、无无用依赖、无新增诊断错误。
- 检查 Spring Boot 3 基线：Java release 17、Jakarta API、OpenAPI 3、`@ConfigurationProperties`、`AutoConfiguration.imports`。
- 检查分层：Controller 接入、Service 业务与事务、Mapper 数据访问、Entity 持久化、Form/DTO/VO 契约边界清晰。
- 检查事务与数据：事务声明 `rollbackFor = Exception.class`；批量与状态写入有业务范围；复杂查询进入 XML；分页有稳定排序。
- 涉及表结构或初始化数据时，确认 MySQL、DM、SQLite 脚本均已同步，且方言差异不改变业务语义。

## 6.4 完成清单

- [ ] 变更与需求直接相关，无顺手重构或无用抽象
- [ ] 新增测试使用 JUnit Jupiter，或已说明未补测试的客观原因
- [ ] 未混用 Controller、Service、Mapper、Entity 与接口模型职责
- [ ] Java、Jakarta、OpenAPI 3 与 starter 自动装配符合当前基线
- [ ] 事务、状态流转、稳定分页和批量操作边界已核对
- [ ] 数据库变更已同步三种方言脚本
- [ ] 已运行获准的检查，失败项与未验证项均已如实记录
