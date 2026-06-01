<template>
  <div class="rich-editor-wrap">
    <QuillEditor
      ref="editorRef"
      v-model:content="innerContent"
      content-type="html"
      theme="snow"
      :read-only="false"
      :toolbar="toolbarOptions"
      @ready="handleReady"
    />
  </div>
</template>

<script setup>
import { ref, watch, onBeforeUnmount } from 'vue'
import { QuillEditor } from '@vueup/vue-quill'
import '@vueup/vue-quill/dist/vue-quill.snow.css'
import { ElMessage } from 'element-plus'

const props = defineProps({
  modelValue: {
    type: String,
    default: ''
  },
  uploadImage: {
    type: Function,
    required: true
  }
})

const emit = defineEmits(['update:modelValue'])

const editorRef = ref(null)
const quill = ref(null)
const innerContent = ref(props.modelValue || '')

const toolbarOptions = [
  [{ header: [1, 2, 3, false] }],
  ['bold', 'italic', 'underline', 'strike'],
  [{ list: 'ordered' }, { list: 'bullet' }],
  [{ color: [] }, { background: [] }],
  [{ align: [] }],
  ['blockquote', 'code-block', 'link', 'image'],
  ['clean']
]

watch(
  () => props.modelValue,
  (val) => {
    if (val !== innerContent.value) innerContent.value = val || ''
  }
)

watch(innerContent, (val) => {
  emit('update:modelValue', val || '')
})

const pickImageFile = () =>
  new Promise((resolve) => {
    const input = document.createElement('input')
    input.type = 'file'
    input.accept = 'image/*'
    input.onchange = () => resolve(input.files?.[0] || null)
    input.click()
  })

const toDataUrl = (imgFile) =>
  new Promise((resolve, reject) => {
    const reader = new FileReader()
    reader.onload = () => resolve(reader.result)
    reader.onerror = reject
    reader.readAsDataURL(imgFile)
  })

const resolveImageUrl = (data) => {
  if (!data) return ''
  if (typeof data === 'string') return data
  return data.url || data.Url || data.StoragePath || data.path || ''
}

const normalizeUrl = (url) => {
  if (!url) return ''
  if (/^https?:\/\//i.test(url)) return url
  if (url.startsWith('/')) return url
  return `/${url}`
}

const insertImageToEditor = (imageUrl) => {
  if (!quill.value || !imageUrl) return
  const range = quill.value.getSelection(true)
  const index = range ? range.index : quill.value.getLength()
  quill.value.insertEmbed(index, 'image', imageUrl, 'user')
  quill.value.setSelection(index + 1, 0)
}

const uploadAndInsert = async (file) => {
  if (!file) return
  if (!file.type.startsWith('image/')) {
    ElMessage.warning('只能上传图片文件')
    return
  }

  // Try server upload first.
  const res = await props.uploadImage(file)
  if (res?.success) {
    const url = normalizeUrl(resolveImageUrl(res.data))
    if (url) {
      insertImageToEditor(url)
      return
    }
  }

  // Fallback for missing backend endpoint: inline base64 image.
  try {
    const dataUrl = await toDataUrl(file)
    insertImageToEditor(dataUrl)
    ElMessage.warning('服务端未启用图片上传，已以内嵌图片方式插入')
  } catch {
    ElMessage.error(res?.error || '图片上传失败')
  }
}

const onToolbarImageClick = async () => {
  const file = await pickImageFile()
  await uploadAndInsert(file)
}

const onPaste = async (e) => {
  const items = e.clipboardData?.items || []
  for (const item of items) {
    if (item.type && item.type.startsWith('image/')) {
      e.preventDefault()
      const file = item.getAsFile()
      await uploadAndInsert(file)
      return
    }
  }
}

const handleReady = (editor) => {
  quill.value = editor
  editor.enable(true)
  const toolbar = editor.getModule('toolbar')
  if (toolbar) toolbar.addHandler('image', onToolbarImageClick)
  editor.root.addEventListener('paste', onPaste)
}

onBeforeUnmount(() => {
  if (quill.value?.root) {
    quill.value.root.removeEventListener('paste', onPaste)
  }
})
</script>

<style scoped>
.rich-editor-wrap :deep(.ql-container) {
  min-height: 320px;
}
</style>

