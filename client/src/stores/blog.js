import { defineStore } from 'pinia'
import { ref } from 'vue'
import axios from 'axios'

function normalizeResult(payload) {
  let data = payload

  if (typeof data === 'string') {
    try {
      const fixed = data
        .replace(/\bTrue\b/g, 'true')
        .replace(/\bFalse\b/g, 'false')
      data = JSON.parse(fixed)
    } catch {
      return { success: false, data: null, error: 'Invalid JSON response' }
    }
  }

  if (!data || data.result == null) {
    return { success: false, data: null, error: 'Invalid response format' }
  }

  if (Array.isArray(data.result)) {
    const first = data.result[0]
    if (!first) return { success: false, data: null, error: 'Empty result' }
    return {
      success: first.success === true,
      data: first.data ?? null,
      error: first.error || null
    }
  }

  return {
    success: data.result.success === true,
    data: data.result.data ?? null,
    error: data.result.error || null
  }
}

export const useBlogStore = defineStore('blog', () => {
  const posts = ref([])
  const currentPost = ref(null)
  const comments = ref([])
  const postImages = ref([])

  const token = ref(localStorage.getItem('blog_token') || '')
  const user = ref(JSON.parse(localStorage.getItem('blog_user') || '{}'))
  const isAuthenticated = ref(!!token.value)

  const loginCaptcha = ref(null)
  const loginCaptchaCode = ref('')

  const fetchLoginCaptcha = async () => {
    try {
      const response = await axios.post('/root/BlogService/GetLoginCaptcha', {})
      const parsed = normalizeResult(response.data)
      if (parsed.success) {
        loginCaptcha.value = parsed.data
        loginCaptchaCode.value = ''
        return { success: true }
      }
      return { success: false, error: parsed.error || '获取验证码失败' }
    } catch (error) {
      console.error('Fetch login captcha error:', error)
      return { success: false, error: '获取验证码失败' }
    }
  }

  const fetchPosts = async (publishedOnly = true) => {
    try {
      const response = await axios.get('/root/BlogService/GetPosts')
      const parsed = normalizeResult(response.data)
      posts.value = parsed.success && Array.isArray(parsed.data) ? parsed.data : []

      if (publishedOnly) {
        posts.value = posts.value.filter((p) => p.Published !== false)
      }

      // Newest first for visitor mode/home list.
      posts.value = posts.value.slice().sort((a, b) => {
        const ta = a?.CreatedAt ? new Date(a.CreatedAt).getTime() : 0
        const tb = b?.CreatedAt ? new Date(b.CreatedAt).getTime() : 0
        if (tb !== ta) return tb - ta
        const ia = Number(a?.ID ?? a?.RowID ?? 0)
        const ib = Number(b?.ID ?? b?.RowID ?? 0)
        return ib - ia
      })
    } catch (error) {
      console.error('Fetch posts error:', error)
      posts.value = []
    }
  }

  const fetchPost = async (id) => {
    try {
      const response = await axios.post('/root/BlogService/GetPost', { ID: id })
      const parsed = normalizeResult(response.data)
      currentPost.value = parsed.success ? parsed.data : null
    } catch (error) {
      console.error('Fetch post error:', error)
      currentPost.value = null
    }
  }

  const createPost = async (postData) => {
    try {
      const response = await axios.post('/root/BlogService/CreatePost', {
        Token: token.value,
        Title: postData.title,
        Content: postData.content,
        Summary: postData.summary,
        Author: postData.author,
        Published: postData.published
      })
      const parsed = normalizeResult(response.data)
      if (parsed.success) return { success: true, data: parsed.data }
      return { success: false, message: parsed.error || 'Create post failed' }
    } catch (error) {
      console.error('Create post error:', error)
      return { success: false, message: error.response?.data?.error || 'Create post failed' }
    }
  }

  const updatePost = async (id, postData) => {
    try {
      const response = await axios.post('/root/BlogService/UpdatePost', {
        Token: token.value,
        ID: id,
        Title: postData.title,
        Content: postData.content,
        Summary: postData.summary,
        Author: postData.author,
        Published: postData.published
      })
      return normalizeResult(response.data).success
    } catch (error) {
      console.error('Update post error:', error)
      return false
    }
  }

  const deletePost = async (id) => {
    try {
      const response = await axios.post('/root/BlogService/DeletePost', {
        Token: token.value,
        ID: id
      })
      const ok = normalizeResult(response.data).success
      return ok ? { success: true, message: '文章删除成功' } : { success: false, message: '删除失败' }
    } catch (error) {
      console.error('Delete post error:', error)
      return { success: false, message: error.message || '删除失败' }
    }
  }

  const fetchComments = async (postId) => {
    try {
      const response = await axios.get(`/root/BlogService/GetComments/${postId}`)
      const parsed = normalizeResult(response.data)
      comments.value = parsed.success && Array.isArray(parsed.data) ? parsed.data : []
    } catch (error) {
      console.error('Fetch comments error:', error)
      comments.value = []
    }
  }

  const fetchPostImages = async (postId) => {
    try {
      const response = await axios.post('/root/BlogService/GetPostImages', { PostID: postId })
      const parsed = normalizeResult(response.data)
      const imgs = parsed.success && Array.isArray(parsed.data) ? parsed.data : []
      postImages.value = imgs.map((img) => ({
        ...img,
        url: img.url || img.StoragePath || ''
      }))
    } catch (error) {
      console.error('Fetch post images error:', error)
      postImages.value = []
    }
  }

  const createComment = async (commentData) => {
    try {
      const response = await axios.post('/root/BlogService/CreateComment', {
        PostID: commentData.postId,
        AuthorName: commentData.authorName,
        AuthorEmail: commentData.authorEmail,
        Content: commentData.content
      })
      return normalizeResult(response.data).success
    } catch (error) {
      console.error('Create comment error:', error)
      return false
    }
  }

  const deleteComment = async (id) => {
    try {
      const response = await axios.delete(`/root/BlogService/DeleteComment/${id}`, {
        data: { Token: token.value }
      })
      return normalizeResult(response.data).success
    } catch (error) {
      console.error('Delete comment error:', error)
      return false
    }
  }

  const addImagesToPost = async (postId, imageIds) => {
    try {
      const response = await axios.post('/root/BlogService/AddImagesToPost', {
        Token: token.value,
        PostID: postId,
        ImageIDs: imageIds
      })
      return normalizeResult(response.data).success
    } catch (error) {
      console.error('Add images to post error:', error)
      return false
    }
  }

  const createPostWithImages = async (postData, imageIds = []) => {
    try {
      const response = await axios.post('/root/BlogService/CreatePostWithImages', {
        Token: token.value,
        Title: postData.title,
        Content: postData.content,
        Summary: postData.summary || '',
        Author: postData.author,
        Published: postData.published || false,
        ImageIDs: imageIds,
        CoverImageID: 0
      })
      return normalizeResult(response.data).success
    } catch (error) {
      console.error('Create post with images error:', error)
      return false
    }
  }

  const uploadImage = async (file) => {
    try {
      const reader = new FileReader()
      const imageData = await new Promise((resolve, reject) => {
        reader.onload = () => resolve(reader.result.split(',')[1])
        reader.onerror = reject
        reader.readAsDataURL(file)
      })

      const response = await axios.post('/root/BlogService/UploadImage', {
        Token: token.value,
        FileName: file.name,
        MimeType: file.type,
        ImageData: imageData
      })

      const parsed = normalizeResult(response.data)
      if (parsed.success) return { success: true, data: parsed.data }
      return { success: false, error: parsed.error || '上传失败' }
    } catch (error) {
      console.error('Upload image error:', error)
      return { success: false, error: error.response?.data?.error || '上传失败' }
    }
  }

  const login = async (username, password) => {
    try {
      const response = await axios.post('/root/BlogService/Login', {
        Username: username,
        Password: password,
        CaptchaID: loginCaptcha.value?.captcha_id || '',
        CaptchaCode: loginCaptchaCode.value || ''
      })
      const parsed = normalizeResult(response.data)

      if (!parsed.success || !parsed.data?.token) {
        return { success: false, error: parsed.error || '用户名或密码错误' }
      }

      token.value = parsed.data.token
      user.value = {
        id: parsed.data.user_id,
        username: parsed.data.username
      }
      isAuthenticated.value = true

      localStorage.setItem('blog_token', token.value)
      localStorage.setItem('blog_user', JSON.stringify(user.value))
      return { success: true, user: user.value }
    } catch (error) {
      console.error('Login error:', error)
      return { success: false, error: error.response?.data?.error || '登录失败' }
    }
  }

  const logout = () => {
    token.value = ''
    user.value = {}
    isAuthenticated.value = false
    localStorage.removeItem('blog_token')
    localStorage.removeItem('blog_user')
  }

  const checkAuth = () => {
    const ok = !!(token.value && user.value?.id)
    isAuthenticated.value = ok
    return ok
  }

  const verifyToken = async () => {
    if (!token.value) return { success: false, valid: false }

    try {
      const response = await axios.post('/root/BlogService/VerifyToken', {
        Token: token.value
      })
      const parsed = normalizeResult(response.data)

      if (!parsed.success) return { success: false, valid: false }
      if (parsed.data?.valid === true) {
        return {
          success: true,
          valid: true,
          user: { id: parsed.data.user_id, username: parsed.data.username }
        }
      }

      logout()
      return { success: true, valid: false }
    } catch (error) {
      console.error('Verify token error:', error)
      return { success: false, valid: true }
    }
  }

  const checkAuthWithVerification = async () => {
    if (!checkAuth()) return false

    const result = await verifyToken()
    if (result?.success && result.valid === false) {
      logout()
      return false
    }

    return true
  }

  const changePassword = async (oldPassword, newPassword) => {
    try {
      const response = await axios.post('/root/BlogService/ChangePassword', {
        Token: token.value,
        OldPassword: oldPassword,
        NewPassword: newPassword
      })
      const parsed = normalizeResult(response.data)
      if (parsed.success) return { success: true }
      return { success: false, error: parsed.error || '修改密码失败' }
    } catch (error) {
      console.error('Change password error:', error)
      return { success: false, error: error.response?.data?.error || '修改密码失败' }
    }
  }

  return {
    posts,
    currentPost,
    comments,
    postImages,
    token,
    user,
    isAuthenticated,
    loginCaptcha,
    loginCaptchaCode,
    fetchLoginCaptcha,
    fetchPosts,
    fetchPost,
    fetchPostImages,
    createPost,
    createPostWithImages,
    addImagesToPost,
    updatePost,
    deletePost,
    fetchComments,
    createComment,
    deleteComment,
    uploadImage,
    login,
    logout,
    checkAuth,
    verifyToken,
    checkAuthWithVerification,
    changePassword
  }
})

