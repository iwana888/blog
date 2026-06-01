<template>
  <div class="login-page">
    <div class="login-container">
      <el-card class="login-card">
        <template #header>
          <div class="login-header">
            <h2 class="login-title">
              <el-icon><UserFilled /></el-icon>
              管理员登录
            </h2>
          </div>
        </template>

        <el-form
          :model="loginForm"
          :rules="rules"
          ref="loginFormRef"
          @submit.prevent="handleLogin"
          class="login-form"
        >
          <el-form-item prop="username">
            <el-input
              v-model="loginForm.username"
              placeholder="请输入用户名"
              size="large"
              :prefix-icon="User"
            />
          </el-form-item>

          <el-form-item prop="password">
            <el-input
              v-model="loginForm.password"
              type="password"
              placeholder="请输入密码"
              size="large"
              :prefix-icon="Lock"
              show-password
            />
          </el-form-item>

          <el-form-item prop="captchaCode">
            <div class="captcha-row">
              <el-input
                v-model="loginForm.captchaCode"
                placeholder="请输入验证码"
                size="large"
              />
              <div
                class="captcha-image"
                v-html="captchaSvg"
                @click="refreshCaptcha"
                title="点击刷新验证码"
              />
            </div>
          </el-form-item>

          <el-form-item>
            <el-button
              type="primary"
              size="large"
              :loading="loading"
              @click="handleLogin"
              class="login-btn"
            >
              {{ loading ? '登录中...' : '登录' }}
            </el-button>
          </el-form-item>

          <el-alert
            v-if="error"
            :title="error"
            type="error"
            show-icon
            :closable="false"
          />
        </el-form>
      </el-card>

      <div class="login-hint">
        <p>默认账号: admin</p>
        <p>默认密码: admin123</p>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useBlogStore } from '../stores/blog'
import { User, Lock, UserFilled } from '@element-plus/icons-vue'

const router = useRouter()
const blogStore = useBlogStore()

const loginForm = ref({
  username: '',
  password: '',
  captchaCode: ''
})

const loading = ref(false)
const error = ref('')
const loginFormRef = ref()

const captchaSvg = computed(() => blogStore.loginCaptcha?.captcha_svg || '')

const rules = {
  username: [{ required: true, message: '请输入用户名', trigger: 'blur' }],
  password: [
    { required: true, message: '请输入密码', trigger: 'blur' },
    { min: 6, message: '密码长度不能少于6个字符', trigger: 'blur' }
  ],
  captchaCode: [{ required: true, message: '请输入验证码', trigger: 'blur' }]
}

const refreshCaptcha = async () => {
  const result = await blogStore.fetchLoginCaptcha()
  if (!result.success) error.value = result.error || '获取验证码失败'
}

const handleLogin = async () => {
  if (loading.value) return

  try {
    await loginFormRef.value.validate()
  } catch {
    return
  }

  loading.value = true
  error.value = ''
  blogStore.loginCaptchaCode = loginForm.value.captchaCode

  try {
    const result = await blogStore.login(loginForm.value.username, loginForm.value.password)

    if (result.success) {
      router.push('/admin')
    } else {
      error.value = result.error || '用户名或密码错误'
      loginForm.value.captchaCode = ''
      await refreshCaptcha()
    }
  } catch (err) {
    error.value = '登录失败，请重试'
    console.error('Login error:', err)
    await refreshCaptcha()
  } finally {
    loading.value = false
  }
}

onMounted(() => {
  refreshCaptcha()
})
</script>

<style scoped>
.login-page {
  min-height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  padding: 20px;
}

.login-container {
  width: 100%;
  max-width: 400px;
}

.login-card {
  border: none;
  box-shadow: 0 20px 40px rgba(0, 0, 0, 0.15);
  border-radius: 12px;
}

.login-header {
  text-align: center;
}

.login-title {
  margin: 0;
  color: #1f2937;
  font-size: 24px;
  font-weight: 600;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
}

.login-btn {
  width: 100%;
}

.captcha-row {
  display: flex;
  gap: 10px;
  width: 100%;
}

.captcha-image {
  width: 160px;
  height: 50px;
  border: 1px solid #dcdfe6;
  border-radius: 4px;
  cursor: pointer;
  overflow: hidden;
  flex-shrink: 0;
}

.captcha-image :deep(svg) {
  display: block;
  width: 100%;
  height: 100%;
}

.login-hint {
  text-align: center;
  color: #7f8c8d;
  font-size: 0.9rem;
  padding-top: 1rem;
  border-top: 1px solid #ecf0f1;
}

.login-hint p {
  margin: 0.25rem 0;
}
</style>

