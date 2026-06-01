<template>
  <div class="page">
    <el-page-header title="创建文章" content="撰写新文章" @back="goBack" />

    <el-form ref="formRef" :model="form" :rules="rules" label-width="90px" class="mt">
      <el-form-item label="标题" prop="title">
        <el-input v-model="form.title" placeholder="请输入文章标题" />
      </el-form-item>

      <el-form-item label="作者" prop="author">
        <el-input v-model="form.author" placeholder="请输入作者名" />
      </el-form-item>

      <el-form-item label="摘要" prop="summary">
        <el-input v-model="form.summary" type="textarea" :rows="3" placeholder="一句话介绍本文（可选）" />
      </el-form-item>

      <el-form-item label="内容" prop="content">
        <RichTextEditor v-model="form.content" :upload-image="uploadImage" />
      </el-form-item>

      <el-form-item>
        <el-checkbox v-model="form.published">立即发布</el-checkbox>
      </el-form-item>

      <el-form-item>
        <el-button type="primary" :loading="submitting" @click="submit">保存文章</el-button>
        <el-button @click="goBack">取消</el-button>
      </el-form-item>
    </el-form>
  </div>
</template>

<script setup>
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { useBlogStore } from '../stores/blog'
import { ElMessage } from 'element-plus'
import RichTextEditor from '../components/RichTextEditor.vue'

const router = useRouter()
const blogStore = useBlogStore()

const formRef = ref()
const submitting = ref(false)
const form = ref({
  title: '',
  author: '',
  summary: '',
  content: '',
  published: false
})

const rules = {
  title: [{ required: true, message: '请输入标题', trigger: 'blur' }],
  author: [{ required: true, message: '请输入作者', trigger: 'blur' }],
  content: [{ required: true, message: '请输入文章内容', trigger: 'blur' }]
}

const goBack = () => router.push('/admin')

const uploadImage = async (file) => blogStore.uploadImage(file)

const submit = async () => {
  try {
    await formRef.value.validate()
  } catch {
    return
  }

  submitting.value = true
  const result = await blogStore.createPost(form.value)
  submitting.value = false

  if (result.success) {
    ElMessage.success('文章创建成功')
    router.push('/admin')
  } else {
    ElMessage.error(result.message || '创建失败')
  }
}
</script>

<style scoped>
.page {
  max-width: 1100px;
  margin: 0 auto;
  padding: 16px 0;
}

.mt {
  margin-top: 16px;
}
</style>

