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
