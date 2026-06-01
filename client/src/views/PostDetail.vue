<template>
  <div class="post-detail">
    <div v-if="loading" class="loading-container">
      <el-skeleton :rows="10" animated />
    </div>

    <el-result
      v-else-if="!post"
      icon="error"
      title="文章不存在"
      sub-title="你访问的文章不存在或已被删除"
    >
      <template #extra>
        <el-button type="primary" @click="$router.push('/')">返回首页</el-button>
      </template>
    </el-result>

    <article v-else class="post">
      <el-page-header
        title="文章详情"
        :content="post.Title"
        @back="$router.go(-1)"
        class="page-header"
      />

      <el-card class="post-card">
        <template #header>
          <div class="post-header">
            <h1 class="post-title">{{ post.Title }}</h1>
            <div class="post-meta">
              <el-tag type="info">
                <el-icon><User /></el-icon>
                作者: {{ post.Author }}
              </el-tag>
              <el-tag type="primary">
                <el-icon><Calendar /></el-icon>
                {{ formatDate(post.CreatedAt) }}
              </el-tag>
            </div>
          </div>
        </template>

        <div class="post-content ql-editor" v-html="renderedContent"></div>
      </el-card>
    </article>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import { useBlogStore } from '../stores/blog'
import { User, Calendar } from '@element-plus/icons-vue'

const route = useRoute()
const blogStore = useBlogStore()

const loading = ref(true)
const post = ref(null)

const formatDate = (dateStr) => {
  if (!dateStr) return ''
  return new Date(dateStr).toLocaleString('zh-CN')
}

const normalizeImageUrl = (url) => {
  if (!url) return ''
  if (/^(data:|blob:)/i.test(url)) return url
  if (/^https?:\/\//i.test(url)) return url
  if (url.startsWith('/')) return url
  return `/${url}`
}

const toReadOnlyContent = (content) => {
  if (!content) return ''

  let html = content

  // Normalize all image URLs to runtime path.
  html = html.replace(/<img[^>]*src="([^"]+)"[^>]*>/gi, (match, src) => {
    const safeSrc = normalizeImageUrl(src)
    return match.replace(`src="${src}"`, `src="${safeSrc}"`)
  })

  // Remove Quill editing helper elements in read mode.
  html = html.replace(/<span class="ql-ui"[^>]*>.*?<\/span>/gi, '')

  return html
}

const renderedContent = computed(() => toReadOnlyContent(post.value?.Content || ''))

onMounted(async () => {
  try {
    await blogStore.fetchPost(route.params.id)
    post.value = blogStore.currentPost || null
  } finally {
    loading.value = false
  }
})
</script>

<style scoped>
.post-detail {
  max-width: 1100px;
  margin: 0 auto;
  padding: 20px;
}

.loading-container {
  padding: 40px 0;
}

.page-header {
  margin-bottom: 20px;
}

.post-card {
  border: none;
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.1);
}

.post-title {
  font-size: 30px;
  margin: 0 0 14px 0;
  color: #1f2937;
  line-height: 1.35;
}

.post-meta {
  display: flex;
  gap: 10px;
  flex-wrap: wrap;
}

.post-content {
  min-height: 180px;
  color: #374151;
  line-height: 1.8;
  font-size: 16px;
  padding: 0;
}

.post-content :deep(img) {
  max-width: 100%;
  height: auto;
  border-radius: 8px;
  margin: 14px 0;
  display: block;
}

.post-content :deep(.ql-ui) {
  display: none !important;
}

@media (max-width: 768px) {
  .post-detail {
    padding: 14px;
  }

  .post-title {
    font-size: 24px;
  }
}
</style>
