# px-websocket-spring-boot-starter 开发者指南

> **模块职责**：基于 Spring WebSocket 提供实时双向通信能力，内置登录用户握手拦截、JSON 消息分发、会话管理及消息发送工具，支持向指定用户或全体推送消息。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-websocket-spring-boot-starter</artifactId>
</dependency>
```

---

## 二、配置项

```yaml
px:
  websocket:
    path: /ws   # WebSocket 连接路径（默认 /ws）
```

> 默认路径 `/ws`，前端连接地址为 `ws://{host}:{port}/ws`，通常无需修改。

---

## 三、消息格式（JSON 协议）

所有消息均使用 JSON 格式，包含 `type` 和 `content` 两个字段：

```json
{
  "type": "xxx.notify",
  "content": {
    "title": "您有新消息",
    "body": "xxx处理完成"
  }
}
```

- `type`：消息类型标识符，与 `WebSocketMessageListener.getType()` 对应
- `content`：消息体，由各业务 Listener 定义具体结构

---

## 四、接收消息：实现 WebSocketMessageListener

定义消息类型（`content` 对应的 Java 对象）并实现监听器：

```java
import com.zdpx.pxframework.websocket.listener.WebSocketMessageListener;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.WebSocketSession;

// 消息体 DTO
@Data
public class XxxMessage {
    private String bizId;
    private String action;
}

// 消息监听器
@Component
public class XxxMessageListener implements WebSocketMessageListener<XxxMessage> {

    @Override
    public String getType() {
        return "xxx.action";   // 必须与前端发送的 type 字段一致
    }

    @Override
    public void onMessage(WebSocketSession session, XxxMessage message) {
        // 获取当前登录用户
        LoginUser loginUser = WebSocketFrameworkUtil.getLoginUser(session);

        // 处理业务逻辑
        String bizId = message.getBizId();
        // ...

        // 如需回复，直接调用 sender 推送
    }
}
```

---

## 五、推送消息：使用 WebSocketMessageSender

```java
import com.zdpx.pxframework.websocket.sender.WebSocketMessageSender;

@Resource
private WebSocketMessageSender webSocketMessageSender;
```

### 5.1 推送给指定用户

```java
// 推送对象（自动序列化为 JSON）
XxxNotify notify = new XxxNotify();
notify.setTitle("处理完成");
notify.setContent("xxx已完成处理");
webSocketMessageSender.sendUserObject(userId, "xxx.notify", notify);

// 推送字符串
webSocketMessageSender.sendUser(userId, "xxx.notify", "{\"title\":\"完成\"}");
```

### 5.2 广播给全体在线用户

```java
// 广播对象
webSocketMessageSender.sendObject("system.broadcast", broadcastMessage);

// 广播字符串
webSocketMessageSender.send("system.broadcast", "{\"msg\":\"系统维护通知\"}");
```

### 5.3 推送给指定 Session

```java
// 适用于需要精确控制 Session 的场景
webSocketMessageSender.sendSessionObject(sessionId, "xxx.result", resultData);
```

---

## 六、获取当前连接用户

在 `WebSocketMessageListener.onMessage` 中，通过工具类从 Session 中获取已认证的登录用户：

```java
import com.zdpx.pxframework.websocket.util.WebSocketFrameworkUtil;

@Override
public void onMessage(WebSocketSession session, XxxMessage message) {
    LoginUser loginUser = WebSocketFrameworkUtil.getLoginUser(session);
    if (loginUser == null) {
        // 未认证连接（正常情况下不会出现，握手时已拦截）
        return;
    }
    String userId = loginUser.getId();
    // 业务处理...
}
```

---

## 七、常见使用场景

### 场景 1：业务完成后主动推送通知

```java
// Service 层，业务处理完成后推送给对应用户
@Resource
private WebSocketMessageSender webSocketMessageSender;

public void processAsync(String taskId, String userId) {
    // 执行耗时业务
    doProcess(taskId);

    // 完成后推送通知
    Map<String, Object> msg = new HashMap<>();
    msg.put("taskId", taskId);
    msg.put("status", "completed");
    webSocketMessageSender.sendUserObject(userId, "task.complete", msg);
}
```

### 场景 2：系统广播公告

```java
public void broadcastAnnouncement(String title, String content) {
    Map<String, Object> msg = new HashMap<>();
    msg.put("title", title);
    msg.put("content", content);
    msg.put("time", LocalDateTime.now().toString());
    webSocketMessageSender.sendObject("system.announcement", msg);
}
```

### 场景 3：接收前端操作指令

```java
@Component
public class TerminalCommandListener implements WebSocketMessageListener<TerminalCommand> {

    @Override
    public String getType() {
        return "terminal.command";
    }

    @Override
    public void onMessage(WebSocketSession session, TerminalCommand command) {
        LoginUser user = WebSocketFrameworkUtil.getLoginUser(session);
        // 处理前端发来的指令
        String result = terminalService.execute(user.getId(), command.getCmd());
        // 回复执行结果
        webSocketMessageSender.sendUserObject(user.getId(), "terminal.result",
            Map.of("output", result));
    }
}
```

---

## 八、前端连接示例

```javascript
const token = localStorage.getItem('token');
const ws = new WebSocket(`ws://localhost:8080/ws?token=${token}`);

ws.onopen = () => console.log('WebSocket 已连接');
ws.onmessage = (event) => {
    const msg = JSON.parse(event.data);
    console.log('收到消息:', msg.type, msg.content);
};

// 发送消息
ws.send(JSON.stringify({
    type: 'xxx.action',
    content: { bizId: '123', action: 'start' }
}));
```

---

## 九、注意事项

- **认证自动处理**：握手时 `LoginUserHandshakeInterceptor` 自动从请求参数 `token` 中解析用户，无需业务代码手动处理
- **`getType()` 全局唯一**：不同 Listener 的 type 不能重复，否则消息路由冲突
- **不依赖 HTTP 线程上下文**：WebSocket 回调在独立线程中运行，`SecurityContextHolder` 不可用，需通过 `WebSocketFrameworkUtil.getLoginUser(session)` 获取用户
- **连接断开后 Session 自动清理**：框架自动管理 Session 生命周期，业务代码无需手动管理
- **多实例部署**：默认使用本地 Session 管理，多实例间消息无法互通；如需跨实例推送，需扩展 `WebSocketMessageSender` 为基于 Redis Pub/Sub 的实现
