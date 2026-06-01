<template>
  <div id="app">
    <el-container class="app-container">
      <el-header class="app-header">
        <el-menu
          :default-active="$route.path"
          mode="horizontal"
          :ellipsis="false"
          class="nav-menu"
          router
        >
          <el-menu-item index="/" class="nav-brand">
            <el-icon><Reading /></el-icon>
            <span>博客系统</span>
          </el-menu-item>

          <div class="flex-grow"></div>

          <el-menu-item index="/">
            <el-icon><House /></el-icon>
            <span>首页</span>
          </el-menu-item>

          <el-menu-item v-if="!isLoggedIn" index="/login">
            <el-icon><User /></el-icon>
            <span>管理员登录</span>
          </el-menu-item>

          <el-sub-menu v-else index="admin">
            <template #title>
              <el-icon><Setting /></el-icon>
              <span>管理</span>
            </template>
            <el-menu-item index="/admin">
              <el-icon><Grid /></el-icon>
              <span>管理后台</span>
            </el-menu-item>
            <el-menu-item @click="logout">
              <el-icon><SwitchButton /></el-icon>
              <span>退出登录</span>
            </el-menu-item>
          </el-sub-menu>
        </el-menu>
      </el-header>

      <el-main class="app-main">
        <router-view />
      </el-main>

      <el-footer class="app-footer">
        <p>&copy; 2026 博客系统 - 基于 Delphi mORMot2 和 Vue</p>
      </el-footer>
    </el-container>
  </div>
</template>

<script setup>
import { computed } from 'vue'
import { useRouter } from 'vue-router'
import { useBlogStore } from './stores/blog'

const router = useRouter()
const blogStore = useBlogStore()

const isLoggedIn = computed(() => blogStore.isAuthenticated)

const logout = () => {
  blogStore.logout()
  router.push('/')
}
</script>

<style scoped>
.app-container {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
}

.app-header {
  padding: 0 !important;
  background-color: #2c3e50;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
}

.nav-menu {
  background-color: transparent !important;
  border-bottom: none !important;
  max-width: 1200px;
  margin: 0 auto;
  padding: 0 20px;
}

.nav-menu .el-menu-item,
.nav-menu .el-sub-menu__title {
  color: white !important;
  font-size: 16px;
}

.nav-menu .el-menu-item:hover,
.nav-menu .el-sub-menu__title:hover {
  background-color: rgba(255, 255, 255, 0.1) !important;
  color: #3498db !important;
}

.nav-menu .el-menu-item.is-active {
  color: #3498db !important;
  border-bottom: 2px solid #3498db !important;
}

.nav-brand {
  font-size: 20px !important;
  font-weight: bold;
}

.flex-grow {
  flex-grow: 1;
}

.app-main {
  flex: 1;
  max-width: 1200px;
  margin: 0 auto;
  padding: 20px;
  width: 100%;
}

.app-footer {
  background-color: #2c3e50;
  color: white;
  text-align: center;
  padding: 20px 0;
  margin-top: auto;
}

@media (max-width: 768px) {
  .nav-menu {
    padding: 0 10px;
  }

  .nav-menu .el-menu-item span,
  .nav-menu .el-sub-menu__title span {
    display: none;
  }

  .nav-menu .el-menu-item .el-icon,
  .nav-menu .el-sub-menu__title .el-icon {
    margin-right: 0;
  }

  .app-main {
    padding: 10px;
  }
}

@media (max-width: 480px) {
  .nav-menu {
    padding: 0 5px;
  }

  .nav-brand span {
    display: inline !important;
    font-size: 16px;
  }
}
</style>

<style>
* {
  margin: 0;
  padding: 0;
  box-sizing: border-box;
}

body {
  font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;
  line-height: 1.6;
  color: #333;
  background-color: #f5f5f5;
}

.el-container {
  width: 100%;
}

.el-main {
  overflow-x: hidden;
}
</style>

