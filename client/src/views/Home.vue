<template>
  <div class="home-page">
    <el-page-header title="博客首页" content="欢迎来到博客系统" class="page-header" />

    <div v-if="loading">
      <el-skeleton :rows="8" animated />
    </div>

    <el-empty v-else-if="posts.length === 0" description="暂无文章" />

    <div v-else class="layout">
      <section class="post-list">
        <el-card v-for="post in filteredPosts" :key="post.ID" class="post-card">
          <template #header>
            <router-link :to="`/post/${post.ID}`" class="post-title-link">
              {{ post.Title }}
            </router-link>
          </template>
          <div class="post-meta">
            <span>{{ post.Author }}</span>
            <span>·</span>
            <span>{{ formatDate(post.CreatedAt) }}</span>
          </div>
          <p class="post-summary">{{ post.Summary || '暂无摘要' }}</p>
        </el-card>
      </section>

      <aside class="category-sidebar">
        <el-card shadow="never" class="category-card">
          <template #header>
            <div class="category-title">文章分类</div>
          </template>

          <div
            class="category-item"
            :class="{ active: activeCategory === '全部' }"
            @click="activeCategory = '全部'"
          >
            <span>全部</span>
            <span>{{ posts.length }}</span>
          </div>

          <div
            v-for="item in categories"
            :key="item.name"
            class="category-item"
            :class="{ active: activeCategory === item.name }"
            @click="activeCategory = item.name"
          >
            <span>{{ item.name }}</span>
            <span>{{ item.count }}</span>
          </div>
        </el-card>
      </aside>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useBlogStore } from '../stores/blog'

const blogStore = useBlogStore()
const posts = ref([])
const loading = ref(true)
const activeCategory = ref('全部')

const normalizeCategory = (post) => {
  const raw = post?.Category ?? post?.category ?? ''
  const text = String(raw || '').trim()
  return text || '未分类'
}

const categories = computed(() => {
  const map = new Map()
  for (const post of posts.value) {
    const name = normalizeCategory(post)
    map.set(name, (map.get(name) || 0) + 1)
  }
  return Array.from(map.entries())
    .map(([name, count]) => ({ name, count }))
    .sort((a, b) => b.count - a.count || a.name.localeCompare(b.name, 'zh-CN'))
})

const filteredPosts = computed(() => {
  if (activeCategory.value === '全部') return posts.value
  return posts.value.filter((post) => normalizeCategory(post) === activeCategory.value)
})

const formatDate = (s) => (s ? new Date(s).toLocaleDateString('zh-CN') : '')

onMounted(async () => {
  await blogStore.fetchPosts()
  posts.value = blogStore.posts
  loading.value = false
})
</script>

<style scoped>
.home-page {
  max-width: 1200px;
  margin: 0 auto;
  padding: 0 8px 20px;
}

.layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 280px;
  gap: 20px;
  align-items: start;
}

.post-card {
  margin-bottom: 16px;
}

.post-title-link {
  font-size: 18px;
  font-weight: 600;
  color: #1f2937;
  text-decoration: none;
}

.post-title-link:hover {
  color: #2563eb;
}

.post-meta {
  color: #6b7280;
  font-size: 13px;
  margin-bottom: 8px;
  display: flex;
  gap: 6px;
}

.post-summary {
  margin: 0;
  color: #374151;
  line-height: 1.7;
}

.category-sidebar {
  position: sticky;
  top: 16px;
}

.category-card {
  border-radius: 10px;
}

.category-title {
  font-weight: 600;
  color: #1f2937;
}

.category-item {
  display: flex;
  justify-content: space-between;
  padding: 10px 12px;
  border-radius: 8px;
  cursor: pointer;
  color: #374151;
  margin-bottom: 6px;
}

.category-item:hover {
  background: #f3f4f6;
}

.category-item.active {
  background: #e0ebff;
  color: #1d4ed8;
}

@media (max-width: 900px) {
  .layout {
    grid-template-columns: 1fr;
  }

  .category-sidebar {
    position: static;
    order: -1;
  }
}
</style>

