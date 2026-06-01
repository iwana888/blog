<template>
  <div class="admin-container">
    <el-page-header
      title="管理后台"
      content="文章管理"
      @back="$router.go(-1)"
      class="page-header"
    />

    <el-card class="admin-card">
      <template #header>
        <div class="admin-header">
          <h2 class="admin-title">
            <el-icon><Document /></el-icon>
            文章管理
          </h2>

          <div class="admin-actions">
            <el-button
              type="warning"
              @click="showPasswordDialog = true"
              :icon="Key"
              size="large"
            >
              修改密码
            </el-button>
            <el-button
              type="primary"
              @click="handleCreate"
              :icon="Plus"
              size="large"
            >
              创建新文章
            </el-button>
          </div>
        </div>
      </template>

      <div v-if="loading" class="loading-container">
        <el-skeleton :rows="8" animated />
      </div>

      <div v-else>
        <el-table
          :data="posts"
          stripe
          empty-text="暂无文章数据"
          class="posts-table"
        >
          <el-table-column prop="ID" label="ID" width="80" align="center" />
          <el-table-column prop="Title" label="标题" min-width="200" show-overflow-tooltip />
          <el-table-column prop="Author" label="作者" width="120" align="center" />
          <el-table-column prop="CreatedAt" label="创建时间" width="180" align="center">
            <template #default="{ row }">
              {{ formatDate(row.CreatedAt) }}
            </template>
          </el-table-column>
          <el-table-column label="操作" width="200" align="center" fixed="right">
            <template #default="{ row }">
              <el-button
                type="primary"
                size="small"
                @click="handleEdit(row)"
                :icon="Edit"
              >
                编辑
              </el-button>
              <el-button
                type="danger"
                size="small"
                @click="handleDelete(row)"
                :icon="Delete"
              >
                删除
              </el-button>
            </template>
          </el-table-column>
        </el-table>
      </div>
    </el-card>

    <el-dialog v-model="showPasswordDialog" title="修改管理员密码" width="420px">
      <el-form ref="passwordFormRef" :model="passwordForm" :rules="passwordRules" label-width="110px">
        <el-form-item label="旧密码" prop="oldPassword">
          <el-input v-model="passwordForm.oldPassword" type="password" show-password />
        </el-form-item>
        <el-form-item label="新密码" prop="newPassword">
          <el-input v-model="passwordForm.newPassword" type="password" show-password />
        </el-form-item>
        <el-form-item label="确认新密码" prop="confirmPassword">
          <el-input v-model="passwordForm.confirmPassword" type="password" show-password />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="showPasswordDialog = false">取消</el-button>
        <el-button type="primary" :loading="changingPassword" @click="handleChangePassword">
          保存
        </el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useBlogStore } from '../stores/blog'
import { Document, Plus, Edit, Delete, Key } from '@element-plus/icons-vue'
import { ElMessageBox, ElMessage } from 'element-plus'

const router = useRouter()
const blogStore = useBlogStore()

const loading = ref(true)
const posts = ref([])

const showPasswordDialog = ref(false)
const changingPassword = ref(false)
const passwordFormRef = ref()
const passwordForm = ref({
  oldPassword: '',
  newPassword: '',
  confirmPassword: ''
})

const passwordRules = {
  oldPassword: [{ required: true, message: '请输入旧密码', trigger: 'blur' }],
  newPassword: [
    { required: true, message: '请输入新密码', trigger: 'blur' },
    { min: 6, message: '新密码至少 6 位', trigger: 'blur' }
  ],
  confirmPassword: [
    { required: true, message: '请确认新密码', trigger: 'blur' },
    {
      validator: (_rule, value, callback) => {
        if (value !== passwordForm.value.newPassword) callback(new Error('两次输入的新密码不一致'))
        else callback()
      },
      trigger: 'blur'
    }
  ]
}

const formatDate = (dateStr) => {
  if (!dateStr) return ''
  return new Date(dateStr).toLocaleString('zh-CN')
}

const handleCreate = () => router.push('/admin/post/create')
const handleEdit = (post) => router.push(`/admin/post/edit/${post.ID}`)

const handleDelete = async (post) => {
  try {
    await ElMessageBox.confirm(`确定要删除文章“${post.Title}”吗？此操作不可恢复。`, '确认删除', {
      confirmButtonText: '确定',
      cancelButtonText: '取消',
      type: 'warning'
    })

    const result = await blogStore.deletePost(post.ID)
    if (result.success) {
      ElMessage.success(result.message || '文章删除成功')
      await loadPosts()
    } else {
      ElMessage.error(result.message || '删除文章失败')
    }
  } catch (error) {
    if (error !== 'cancel') ElMessage.error('删除文章失败')
  }
}

const loadPosts = async () => {
  loading.value = true
  await blogStore.fetchPosts(false)
  posts.value = blogStore.posts
  loading.value = false
}

const resetPasswordForm = () => {
  passwordForm.value.oldPassword = ''
  passwordForm.value.newPassword = ''
  passwordForm.value.confirmPassword = ''
  passwordFormRef.value?.clearValidate()
}

const handleChangePassword = async () => {
  try {
    await passwordFormRef.value.validate()
  } catch {
    return
  }

  changingPassword.value = true
  try {
    const result = await blogStore.changePassword(
      passwordForm.value.oldPassword,
      passwordForm.value.newPassword
    )

    if (result.success) {
      ElMessage.success('密码修改成功，请重新登录')
      showPasswordDialog.value = false
      resetPasswordForm()
      blogStore.logout()
      router.push('/login')
    } else {
      ElMessage.error(result.error || '修改密码失败')
    }
  } finally {
    changingPassword.value = false
  }
}

onMounted(loadPosts)
</script>

<style scoped>
.admin-container {
  max-width: 1200px;
  margin: 0 auto;
  padding: 20px;
  min-height: calc(100vh - 160px);
}

.page-header {
  margin-bottom: 20px;
}

.admin-card {
  border: none;
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.1);
}

.admin-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 12px;
}

.admin-actions {
  display: flex;
  gap: 10px;
}

.admin-title {
  margin: 0;
  color: #1f2937;
  font-size: 24px;
  font-weight: 600;
  display: flex;
  align-items: center;
  gap: 8px;
}

.loading-container {
  padding: 40px 0;
}

@media (max-width: 768px) {
  .admin-container {
    padding: 16px;
  }

  .admin-header {
    flex-direction: column;
    align-items: stretch;
  }

  .admin-actions {
    width: 100%;
    flex-direction: column;
  }

  .admin-actions .el-button {
    width: 100%;
  }
}
</style>

