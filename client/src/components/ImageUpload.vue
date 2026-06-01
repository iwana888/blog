<template>
  <div class="image-upload">
    <!-- 上传按钮 -->
    <div v-if="!uploading" class="upload-area">
      <el-upload
        ref="uploadRef"
        :auto-upload="false"
        :show-file-list="false"
        :on-change="handleFileChange"
        :accept="acceptTypes"
        class="upload-button"
      >
        <el-button type="primary" size="small">
          <el-icon><Plus /></el-icon>
          上传图片
        </el-button>
      </el-upload>
    </div>

    <!-- 上传进度 -->
    <div v-if="uploading" class="upload-progress">
      <el-progress 
        :percentage="uploadProgress" 
        :status="uploadStatus"
        :show-text="false"
      />
      <div class="upload-info">
        <span>{{ currentFile?.name }}</span>
        <span>{{ uploadStatusText }}</span>
      </div>
    </div>

    <!-- 预览区域 -->
    <div v-if="uploadedImages.length > 0" class="preview-area">
      <h4>已上传图片 ({{ uploadedImages.length }})</h4>
      <div class="image-list">
        <div 
          v-for="(image, index) in uploadedImages" 
          :key="image.id || index"
          class="image-item"
        >
          <div class="image-preview">
            <img :src="getImageUrl(image.url)" :alt="image.filename" />
            <div class="image-actions">
              <el-button 
                type="danger" 
                size="small" 
                @click="removeImage(index)"
                circle
              >
                <el-icon><Delete /></el-icon>
              </el-button>
            </div>
          </div>
          <div class="image-info">
            <span class="filename">{{ image.filename }}</span>
            <span class="size">{{ formatFileSize(image.size) }}</span>
          </div>
        </div>
      </div>
    </div>

    <!-- 错误提示 -->
    <el-alert
      v-if="errorMessage"
      :title="errorMessage"
      type="error"
      show-icon
      closable
      @close="errorMessage = ''"
      class="error-alert"
    />
  </div>
</template>

<script setup>
import { ref, computed } from 'vue'
import { ElMessage } from 'element-plus'
import { Plus, Delete } from '@element-plus/icons-vue'
import { useBlogStore } from '../stores/blog'

const blogStore = useBlogStore()

// 响应式数据
const uploading = ref(false)
const uploadProgress = ref(0)
const uploadStatus = ref('')
const currentFile = ref(null)
const uploadedImages = ref([])
const errorMessage = ref('')

// 接受的文件类型
const acceptTypes = 'image/jpeg,image/png,image/gif,image/webp'

// 计算属性
const uploadStatusText = computed(() => {
  if (uploadStatus.value === 'success') return '上传成功'
  if (uploadStatus.value === 'exception') return '上传失败'
  return `上传中... ${uploadProgress.value}%`
})

// 方法
const handleFileChange = async (file) => {
  // 验证文件类型
  if (!acceptTypes.includes(file.raw?.type)) {
    ElMessage.error('请上传JPEG、PNG、GIF或WebP格式的图片')
    return
  }

  // 验证文件大小（限制为5MB）
  if (file.raw?.size > 5 * 1024 * 1024) {
    ElMessage.error('图片大小不能超过5MB')
    return
  }

  currentFile.value = file.raw
  await uploadFile(file.raw)
}

const uploadFile = async (file) => {
  uploading.value = true
  uploadProgress.value = 0
  uploadStatus.value = ''
  errorMessage.value = ''

  try {
    // 模拟上传进度
    const progressInterval = setInterval(() => {
      if (uploadProgress.value < 90) {
        uploadProgress.value += 10
      }
    }, 100)

    // 调用store中的上传方法
    const result = await blogStore.uploadImage(file)
    
    clearInterval(progressInterval)
    uploadProgress.value = 100

    if (result.success) {
      uploadStatus.value = 'success'
      uploadedImages.value.push(result.data)
      ElMessage.success('图片上传成功')
      
      // 触发上传成功事件
      emit('upload-success', result.data)
    } else {
      uploadStatus.value = 'exception'
      errorMessage.value = result.error || '上传失败'
      ElMessage.error(errorMessage.value)
    }

    // 重置上传状态
    setTimeout(() => {
      uploading.value = false
      uploadProgress.value = 0
      uploadStatus.value = ''
      currentFile.value = null
    }, 2000)

  } catch (error) {
    uploadStatus.value = 'exception'
    errorMessage.value = '上传过程中发生错误'
    ElMessage.error('上传失败')
    console.error('Upload error:', error)
    
    setTimeout(() => {
      uploading.value = false
      uploadProgress.value = 0
      uploadStatus.value = ''
      currentFile.value = null
    }, 2000)
  }
}

const removeImage = (index) => {
  const removedImage = uploadedImages.value[index]
  uploadedImages.value.splice(index, 1)
  
  // 触发删除事件
  emit('image-removed', removedImage)
  
  ElMessage.success('图片已移除')
}

const getImageUrl = (url) => {
  // 如果URL是绝对路径，直接返回
  if (url.startsWith('http')) {
    return url
  }
  
  // 如果是本地文件路径，可能需要转换为可访问的URL
  // 这里可以根据实际需求调整
  return url
}

const formatFileSize = (bytes) => {
  if (bytes === 0) return '0 B'
  const k = 1024
  const sizes = ['B', 'KB', 'MB', 'GB']
  const i = Math.floor(Math.log(bytes) / Math.log(k))
  return parseFloat((bytes / Math.pow(k, i)).toFixed(2)) + ' ' + sizes[i]
}

// 暴露方法给父组件
const clearImages = () => {
  uploadedImages.value = []
}

const getUploadedImages = () => {
  return uploadedImages.value
}

const setUploadedImages = (images) => {
  uploadedImages.value = images || []
}

// 定义事件
const emit = defineEmits(['upload-success', 'image-removed'])

// 暴露给父组件的方法
defineExpose({
  clearImages,
  getUploadedImages,
  setUploadedImages
})
</script>

<style scoped>
.image-upload {
  width: 100%;
}

.upload-area {
  margin-bottom: 20px;
}

.upload-button {
  display: inline-block;
}

.upload-progress {
  margin-bottom: 20px;
  padding: 10px;
  border: 1px solid #e4e7ed;
  border-radius: 4px;
  background-color: #f5f7fa;
}

.upload-info {
  display: flex;
  justify-content: space-between;
  margin-top: 8px;
  font-size: 12px;
  color: #606266;
}

.preview-area {
  margin-top: 20px;
}

.preview-area h4 {
  margin-bottom: 10px;
  font-size: 14px;
  color: #303133;
}

.image-list {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(120px, 1fr));
  gap: 12px;
}

.image-item {
  border: 1px solid #e4e7ed;
  border-radius: 4px;
  overflow: hidden;
  background-color: #fff;
}

.image-preview {
  position: relative;
  height: 100px;
  overflow: hidden;
}

.image-preview img {
  width: 100%;
  height: 100%;
  object-fit: cover;
}

.image-actions {
  position: absolute;
  top: 4px;
  right: 4px;
  opacity: 0;
  transition: opacity 0.3s;
}

.image-item:hover .image-actions {
  opacity: 1;
}

.image-info {
  padding: 8px;
  font-size: 12px;
}

.filename {
  display: block;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
  color: #303133;
}

.size {
  color: #909399;
}

.error-alert {
  margin-top: 10px;
}
</style>