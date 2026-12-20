import { supabase } from './supabase.js'

const dialog = document.querySelector('#loginDialog')
const loginForm = document.querySelector('#loginForm')
const loginMessage = document.querySelector('#loginMessage')
const dashboard = document.querySelector('#dashboard')
const welcomeTitle = document.querySelector('#welcomeTitle')
const enrollmentState = document.querySelector('#enrollmentState')

document.querySelector('#openLogin').addEventListener('click', () => dialog.showModal())
document.querySelector('#heroLogin').addEventListener('click', () => dialog.showModal())
document.querySelector('#closeLogin').addEventListener('click', () => dialog.close())

loginForm.addEventListener('submit', async (event) => {
  event.preventDefault()
  loginMessage.textContent = 'Connexion en cours…'

  const email = document.querySelector('#email').value.trim()
  const password = document.querySelector('#password').value

  const { error } = await supabase.auth.signInWithPassword({ email, password })

  if (error) {
    loginMessage.textContent = 'Connexion impossible. Vérifiez vos informations.'
    return
  }

  loginMessage.textContent = ''
  dialog.close()
  await renderSession()
})

document.querySelector('#logoutBtn').addEventListener('click', async () => {
  await supabase.auth.signOut()
  dashboard.classList.add('hidden')
  window.location.hash = 'accueil'
})

async function renderSession() {
  const { data: { user } } = await supabase.auth.getUser()

  if (!user) {
    dashboard.classList.add('hidden')
    return
  }

  const { data: profile } = await supabase
    .from('profiles')
    .select('first_name,last_name')
    .eq('id', user.id)
    .maybeSingle()

  const displayName = [profile?.first_name, profile?.last_name].filter(Boolean).join(' ')
  welcomeTitle.textContent = displayName ? `Bienvenue, ${displayName}` : 'Bienvenue dans votre espace IITLC'

  const { data: enrollment } = await supabase
    .from('enrollments')
    .select('current_level,status')
    .eq('student_id', user.id)
    .maybeSingle()

  if (enrollment) {
    enrollmentState.textContent = `${enrollment.current_level} • statut : ${formatStatus(enrollment.status)}`
  } else {
    enrollmentState.textContent = 'Votre inscription académique sera affichée après validation.'
  }

  dashboard.classList.remove('hidden')
  window.location.hash = 'dashboard'
}

function formatStatus(status) {
  const labels = {
    pending: 'en attente',
    active: 'active',
    completed: 'terminée',
    suspended: 'suspendue',
    cancelled: 'annulée',
  }
  return labels[status] ?? status
}

supabase.auth.onAuthStateChange(() => {
  renderSession()
})

renderSession()
