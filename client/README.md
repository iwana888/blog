# Blog Client

基于 Vue 3 的博客系统客户端。

## 技术栈

- **框架**: Vue 3 (Composition API)
- **构建工具**: Vite
- **路由**: Vue Router 4
- **状态管理**: Pinia
- **HTTP客户端**: Axios
- **语言**: JavaScript

## 项目结构

```
client/
├── src/
│   ├── views/              # 页面组件
│   │   ├── Home.vue        # 首页 - 文章列表
│   │   ├── PostDetail.vue  # 文章详情页
│   │   ├── Login.vue       # 管理员登录页
│   │   ├── Admin.vue       # 管理后台
│   │   ├── CreatePost.vue  # 创建文章页
│   │   └── EditPost.vue    # 编辑文章页
│   ├── stores/             # Pinia 状态管理
│   │   ├── auth.js         # 认证状态
│   │   └── blog.js         # 博客数据状态
│   ├── router/             # 路由配置
│   │   └── index.js
│   ├── App.vue             # 根组件
│   ├── main.js             # 应用入口
│   └── style.css           # 全局样式
├── index.html              # HTML 模板
├── package.json            # 项目配置
└── vite.config.js          # Vite 配置
```

## 功能特性

### 公开页面
- **首页** (`/`) - 展示所有已发布的文章
- **文章详情** (`/post/:id`) - 查看文章内容和评论
- **评论功能** - 匿名用户可以发表评论

### 管理页面
- **登录页** (`/login`) - 管理员登录
- **管理后台** (`/admin`) - 文章列表和管理
- **创建文章** (`/admin/post/create`) - 创建新文章
- **编辑文章** (`/admin/post/edit/:id`) - 编辑现有文章

## 安装和运行

### 安装依赖
```bash
npm install
```

### 开发模式
```bash
npm run dev
```
访问 http://localhost:3000

### 生产构建
```bash
npm run build
```
构建产物在 `dist` 目录

### 预览生产构建
```bash
npm run preview
```

## 配置

### API 代理
在 `vite.config.js` 中配置了 API 代理：
```javascript
server: {
  port: 3000,
  proxy: {
    '/api': {
      target: 'http://localhost:8080',
      changeOrigin: true
    }
  }
}
```

### 默认管理员账户
- 用户名: `admin`
- 密码: `admin123`

## 状态管理

### auth.js - 认证状态
- `token` - JWT 令牌
- `user` - 当前用户信息
- `isAuthenticated` - 是否已登录
- `login(username, password)` - 登录
- `logout()` - 登出

### blog.js - 博客数据状态
- `posts` - 文章列表
- `currentPost` - 当前文章
- `comments` - 评论列表
- `fetchPosts(publishedOnly)` - 获取文章列表
- `fetchPost(id)` - 获取单篇文章
- `createPost(data)` - 创建文章
- `updatePost(id, data)` - 更新文章
- `deletePost(id)` - 删除文章
- `fetchComments(postId)` - 获取评论
- `createComment(data)` - 创建评论
- `deleteComment(id)` - 删除评论

## 路由配置

| 路径 | 组件 | 说明 | 认证要求 |
|------|------|------|----------|
| `/` | Home | 首页 | 否 |
| `/post/:id` | PostDetail | 文章详情 | 否 |
| `/login` | Login | 登录页 | 否 |
| `/admin` | Admin | 管理后台 | 是 |
| `/admin/post/create` | CreatePost | 创建文章 | 是 |
| `/admin/post/edit/:id` | EditPost | 编辑文章 | 是 |

## 开发说明

### 添加新页面
1. 在 `src/views/` 创建新组件
2. 在 `src/router/index.js` 添加路由配置
3. 在导航栏添加链接（如需要）

### 添加新 API
1. 在服务端添加新的服务方法
2. 在 `src/stores/blog.js` 添加对应的 API 调用方法
3. 在组件中使用 store 方法

### 样式定制
- 全局样式: `src/style.css`
- 组件样式: 使用 `<style scoped>` 在组件内部

## 浏览器支持

- Chrome (推荐)
- Firefox
- Safari
- Edge

## 故障排除

### API 请求失败
- 确保服务端已启动在 http://localhost:8080
- 检查浏览器控制台的错误信息
- 验证 API 代理配置

### 登录失败
- 检查用户名和密码是否正确
- 确认服务端正常运行
- 查看浏览器控制台的网络请求

### 样式问题
- 清除浏览器缓存
- 重新运行 `npm run dev`
- 检查 CSS 文件是否正确加载

## 性能优化

- 使用 Vite 的快速 HMR
- 组件按需加载（路由懒加载）
- 生产构建时自动代码分割

## 许可证

MIT License