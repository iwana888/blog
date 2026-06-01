<template>
  <div class="page">
    <el-page-header title="编辑文章" content="修改文章内容" @back="goBack" />

    <div v-if="loading" class="loading-wrap">
      <el-skeleton :rows="8" animated />
    </div>

    <el-form v-else ref="formRef" :model="form" :rules="rules" label-width="90px" class="mt">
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
        <el-checkbox v-model="form.published">已发布</el-checkbox>
      </el-form-item>

      <el-form-item>
        <el-button type="primary" :loading="submitting" @click="submit">保存修改</el-button>
        <el-button @click="goBack">取消</el-button>
      </el-form-item>
    </el-form>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useBlogStore } from '../stores/blog'
import { ElMessage } from 'element-plus'
import RichTextEditor from '../components/RichTextEditor.vue'

const route = useRoute()
const router = useRouter()
const blogStore = useBlogStore()

const formRef = ref()
const loading = ref(true)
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

onMounted(async () => {
  await blogStore.fetchPost(route.params.id)
  const post = blogStore.currentPost
  if (!post) {
    ElMessage.error('文章不存在')
    router.push('/admin')
    return
  }

  form.value = {
    title: post.Title || '',
    author: post.Author || '',
    summary: post.Summary || '',
    content: post.Content || '',
    published: !!post.Published
  }
  loading.value = false
})

const submit = async () => {
  try {
    await formRef.value.validate()
  } catch {
    return
  }

  submitting.value = true
  const ok = await blogStore.updatePost(route.params.id, form.value)
  submitting.value = false

  if (ok) {
    ElMessage.success('保存成功')
    router.push('/admin')
  } else {
    ElMessage.error('保存失败')
  }
}
</script>

<style scoped>
.page {
  max-width: 1100px;
  margin: 0 auto;
  padding: 16px 0;
}

.loading-wrap {
  margin-top: 16px;
}

.mt {
  margin-top: 16px;
}
</style>

