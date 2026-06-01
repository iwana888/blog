import { createRouter, createWebHashHistory } from 'vue-router'
import { useBlogStore } from '../stores/blog'

const routes = [
  {
    path: '/',
    name: 'Home',
    component: () => import('../views/Home.vue')
  },
  {
    path: '/post/:id',
    name: 'PostDetail',
    component: () => import('../views/PostDetail.vue')
  },
  {
    path: '/login',
    name: 'Login',
    component: () => import('../views/Login.vue')
  },
  {
    path: '/admin',
    name: 'Admin',
    component: () => import('../views/Admin.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/admin/post/create',
    name: 'CreatePost',
    component: () => import('../views/CreatePost.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/admin/post/edit/:id',
    name: 'EditPost',
    component: () => import('../views/EditPost.vue'),
    meta: { requiresAuth: true }
  }
]

const router = createRouter({
  history: createWebHashHistory(),
  routes
})

// 路由守卫
router.beforeEach(async (to, from, next) => {
  const blogStore = useBlogStore()
  console.log('路由守卫执行，目标路由:', to.path)
  
  // 检查是否需要认证
  if (to.meta.requiresAuth) {
    console.log('路由需要认证，检查认证状态')
    
    // 使用增强的认证检查，包含token验证
    const isAuthenticated = await blogStore.checkAuthWithVerification()
    
    if (isAuthenticated) {
      console.log('用户已认证，允许访问')
      next()
    } else {
      console.log('用户未认证或token过期，跳转到登录页面')
      next('/login')
    }
  } else {
    console.log('路由不需要认证，直接放行')
    next()
  }
})

export default router
