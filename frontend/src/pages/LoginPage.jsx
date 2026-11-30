import React, { useEffect, useRef, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  ArrowLeft,
  Building2,
  Car,
  ChevronDown,
  Lock,
  Mail,
  MessageSquareText,
  Phone,
  Plus,
  ShieldCheck,
  User,
  UserCheck,
  X,
} from 'lucide-react';
import { useAuth } from '../context/AuthContext';

function GoogleLogo({ className = 'w-5 h-5' }) {
  return (
    <svg className={className} viewBox="0 0 24 24" aria-hidden="true">
      <path
        fill="#4285F4"
        d="M23.745 12.27c0-.7-.06-1.4-.19-2.07H12v4.51h6.6c-.29 1.52-1.14 2.82-2.4 3.68v3.05h3.88c2.27-2.09 3.665-5.17 3.665-9.17Z"
      />
      <path
        fill="#34A853"
        d="M12 24c3.24 0 5.95-1.08 7.93-2.91l-3.88-3.05c-1.08.72-2.45 1.16-4.05 1.16-3.12 0-5.77-2.11-6.72-4.96H1.29v3.14C3.26 21.3 7.31 24 12 24Z"
      />
      <path
        fill="#FBBC05"
        d="M5.28 14.24c-.24-.72-.38-1.49-.38-2.24s.14-1.52.38-2.24V6.62H1.29C.47 8.24 0 10.06 0 12s.47 3.76 1.29 5.38l3.99-3.14Z"
      />
      <path
        fill="#EA4335"
        d="M12 4.75c1.77 0 3.35.61 4.6 1.8l3.42-3.42C17.95 1.19 15.24 0 12 0 7.31 0 3.26 2.7 1.29 6.62l3.99 3.14c.95-2.85 3.6-4.96 6.72-4.96Z"
      />
    </svg>
  );
}

export default function LoginPage() {
  const {
    sendOtp,
    verifyOtp,
    completeOtpRegistration,
    googleSignIn,
    completeGoogleRegistration,
    login,
  } = useAuth();
  const navigate = useNavigate();

  const [authMode, setAuthMode] = useState('mobile'); // 'mobile' | 'email'
  const [step, setStep] = useState('phone'); // 'phone' | 'otp' | 'profile'
  const [registrationKind, setRegistrationKind] = useState('otp'); // 'otp' | 'google'

  // Mobile OTP state
  const [phoneDigits, setPhoneDigits] = useState('');
  const [normalizedPhone, setNormalizedPhone] = useState('');
  const [otpDigits, setOtpDigits] = useState(['', '', '', '', '', '']);
  const [demoOtpBanner, setDemoOtpBanner] = useState('');
  const [isExistingUser, setIsExistingUser] = useState(false);
  const [resendTimer, setResendTimer] = useState(0);
  const [verificationToken, setVerificationToken] = useState('');

  // Google account chooser state
  const [showGoogleModal, setShowGoogleModal] = useState(false);
  const [savedGoogleAccounts, setSavedGoogleAccounts] = useState(() => {
    try {
      return JSON.parse(localStorage.getItem('slotza_google_accounts') || '[]');
    } catch {
      return [];
    }
  });
  const [addingGoogleAccount, setAddingGoogleAccount] = useState(false);
  const [googleEmailInput, setGoogleEmailInput] = useState('');
  const [googleNameInput, setGoogleNameInput] = useState('');
  const [selectedGoogleEmail, setSelectedGoogleEmail] = useState('');

  // New user registration state after OTP or Google
  const [profileForm, setProfileForm] = useState({
    name: '',
    role: 'customer',
    vehicle_number: '',
    preferred_language: 'en',
  });

  // Email login fallback state
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');

  const [error, setError] = useState('');
  const [submitting, setSubmitting] = useState(false);

  const otpInputRefs = useRef([]);

  useEffect(() => {
    if (resendTimer <= 0) return;
    const id = setInterval(() => {
      setResendTimer((t) => (t > 0 ? t - 1 : 0));
    }, 1000);
    return () => clearInterval(id);
  }, [resendTimer]);

  function redirectAfterAuth(user) {
    navigate(user.role === 'owner' ? '/owner' : '/home', { replace: true });
  }

  function rememberGoogleAccount(acctEmail, acctName) {
    const cleanEmail = acctEmail.trim().toLowerCase();
    const list = [
      { email: cleanEmail, name: acctName || cleanEmail.split('@')[0] },
      ...savedGoogleAccounts.filter((a) => a.email !== cleanEmail),
    ].slice(0, 4);
    setSavedGoogleAccounts(list);
    localStorage.setItem('slotza_google_accounts', JSON.stringify(list));
  }

  async function handleSendOtp(e, overrideDigits = null) {
    e?.preventDefault();
    const digits = (overrideDigits ?? phoneDigits).replace(/\D/g, '');
    if (digits.length !== 10) {
      setError('Please enter a valid 10-digit mobile number.');
      return;
    }
    setError('');
    setSubmitting(true);
    try {
      const res = await sendOtp(digits);
      setPhoneDigits(digits);
      setNormalizedPhone(res.phone);
      setIsExistingUser(res.is_existing_user);
      setDemoOtpBanner(res.demo_otp || '');
      setOtpDigits(['', '', '', '', '', '']);
      setResendTimer(30);
      setStep('otp');
      setTimeout(() => otpInputRefs.current[0]?.focus(), 100);
    } catch (err) {
      setError(err.message || 'Could not send OTP.');
    } finally {
      setSubmitting(false);
    }
  }

  function handleOtpChange(idx, val) {
    const clean = val.replace(/\D/g, '');
    if (!clean) {
      const next = [...otpDigits];
      next[idx] = '';
      setOtpDigits(next);
      return;
    }

    if (clean.length > 1) {
      const sliced = clean.slice(0, 6).split('');
      const next = ['', '', '', '', '', ''];
      sliced.forEach((d, i) => {
        next[i] = d;
      });
      setOtpDigits(next);
      const focusIdx = Math.min(sliced.length, 5);
      otpInputRefs.current[focusIdx]?.focus();
      return;
    }

    const next = [...otpDigits];
    next[idx] = clean;
    setOtpDigits(next);
    if (idx < 5) {
      otpInputRefs.current[idx + 1]?.focus();
    }
  }

  function handleOtpKeyDown(idx, e) {
    if (e.key === 'Backspace' && !otpDigits[idx] && idx > 0) {
      otpInputRefs.current[idx - 1]?.focus();
    }
  }

  function autoFillDemoOtp() {
    if (!demoOtpBanner || demoOtpBanner.length !== 6) return;
    setOtpDigits(demoOtpBanner.split(''));
  }

  async function handleVerifyOtp(e) {
    e?.preventDefault();
    const code = otpDigits.join('');
    if (code.length !== 6) {
      setError('Enter the 6-digit OTP.');
      return;
    }
    setError('');
    setSubmitting(true);
    try {
      const res = await verifyOtp(normalizedPhone || phoneDigits, code);
      if (res.requires_registration) {
        setRegistrationKind('otp');
        setVerificationToken(res.verification_token);
        setStep('profile');
      } else if (res.user) {
        redirectAfterAuth(res.user);
      }
    } catch (err) {
      setError(err.message || 'OTP verification failed.');
    } finally {
      setSubmitting(false);
    }
  }

  function openGoogleAccountPicker() {
    setError('');
    const clientId = import.meta.env.VITE_GOOGLE_CLIENT_ID;
    if (clientId && window.google?.accounts?.oauth2) {
      try {
        const tokenClient = window.google.accounts.oauth2.initTokenClient({
          client_id: clientId,
          scope: 'openid email profile',
          callback: async (tokenResp) => {
            if (tokenResp?.error || !tokenResp?.access_token) {
              setError(tokenResp?.error_description || 'Google sign-in was cancelled.');
              return;
            }
            setSubmitting(true);
            try {
              const res = await googleSignIn({ access_token: tokenResp.access_token });
              rememberGoogleAccount(res.email, res.name);
              if (res.requires_registration) {
                setRegistrationKind('google');
                setSelectedGoogleEmail(res.email);
                setVerificationToken(res.verification_token);
                setProfileForm((prev) => ({ ...prev, name: res.name || '' }));
                setStep('profile');
              } else if (res.user) {
                redirectAfterAuth(res.user);
              }
            } catch (err) {
              setError(err.message || 'Google sign-in failed.');
            } finally {
              setSubmitting(false);
            }
          },
        });
        tokenClient.requestAccessToken({ prompt: 'select_account' });
        return;
      } catch {
        // fallback to built-in chooser if GIS fails
      }
    }
    setAddingGoogleAccount(savedGoogleAccounts.length === 0);
    setShowGoogleModal(true);
  }

  async function handleSelectGoogleAccount(acctEmail, acctName) {
    const cleanEmail = acctEmail.trim().toLowerCase();
    if (!cleanEmail || !cleanEmail.includes('@')) {
      setError('Please enter a valid Gmail address.');
      return;
    }
    setError('');
    setSubmitting(true);
    try {
      const res = await googleSignIn({ email: cleanEmail, name: acctName });
      rememberGoogleAccount(res.email, res.name);
      setShowGoogleModal(false);
      if (res.requires_registration) {
        setRegistrationKind('google');
        setSelectedGoogleEmail(res.email);
        setVerificationToken(res.verification_token);
        setProfileForm((prev) => ({ ...prev, name: res.name || '' }));
        setStep('profile');
      } else if (res.user) {
        redirectAfterAuth(res.user);
      }
    } catch (err) {
      setError(err.message || 'Google sign-in failed.');
    } finally {
      setSubmitting(false);
    }
  }

  async function handleCompleteProfile(e) {
    e.preventDefault();
    if (profileForm.name.trim().length < 2) {
      setError('Please enter your name.');
      return;
    }
    setError('');
    setSubmitting(true);
    try {
      const payload = {
        verification_token: verificationToken,
        name: profileForm.name.trim(),
        role: profileForm.role,
        preferred_language: profileForm.preferred_language,
        vehicle_number: profileForm.role === 'customer' ? profileForm.vehicle_number : null,
      };
      const user =
        registrationKind === 'google'
          ? await completeGoogleRegistration(payload)
          : await completeOtpRegistration(payload);
      redirectAfterAuth(user);
    } catch (err) {
      setError(err.message || 'Could not complete registration.');
    } finally {
      setSubmitting(false);
    }
  }

  async function handleEmailSubmit(e) {
    e.preventDefault();
    setError('');
    setSubmitting(true);
    try {
      const user = await login(email, password);
      redirectAfterAuth(user);
    } catch (err) {
      setError(err.message || 'Login failed');
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <div className="mobile-shell bg-white justify-between safe-bottom overflow-x-hidden">
      {/* Top full-bleed hero image on Step 1 (Uber-inspired, Slotza parking theme) */}
      {authMode === 'mobile' && step === 'phone' ? (
        <div className="relative w-full h-56 bg-emerald-50 overflow-hidden shrink-0">
          <img
            src="/demo/slotza-hero-parking.jpg"
            alt="Slotza Smart Parking Map"
            className="w-full h-full object-cover"
          />
          <div className="absolute top-4 left-4 inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-white/95 backdrop-blur-sm shadow-sm">
            <span className="w-5 h-5 rounded-md bg-emerald-600 text-white font-black text-xs flex items-center justify-center">
              S
            </span>
            <span className="text-xs font-extrabold text-slate-900">Slotza</span>
          </div>
          <div className="absolute inset-x-0 bottom-0 h-5 bg-gradient-to-t from-white to-transparent" />
        </div>
      ) : (
        <div className="px-5 pt-5 pb-2 safe-top flex items-center justify-between">
          <div className="flex items-center gap-2.5">
            <div className="w-9 h-9 rounded-xl bg-emerald-600 text-white font-black text-base flex items-center justify-center shadow-xs">
              S
            </div>
            <div>
              <div className="text-base font-black text-slate-900 leading-tight">Slotza</div>
              <div className="text-[11px] font-medium text-emerald-700">AI Parking Marketplace</div>
            </div>
          </div>

          {authMode === 'mobile' && step !== 'phone' && (
            <button
              type="button"
              onClick={() => {
                setError('');
                setStep('phone');
              }}
              className="px-3 py-1.5 rounded-xl bg-slate-100 text-xs font-bold text-slate-700 flex items-center gap-1"
            >
              <ArrowLeft className="w-3.5 h-3.5" /> Back
            </button>
          )}
        </div>
      )}

      {/* Main Content */}
      <div className="px-5 pt-3 pb-4 flex-1 flex flex-col justify-between">
        <div>
          {error && !showGoogleModal && (
            <div className="mb-4 p-3 rounded-xl bg-rose-50 border border-rose-200 text-xs font-medium text-rose-800">
              {error}
            </div>
          )}

          {authMode === 'mobile' ? (
            <>
              {/* STEP 1: UBER-STYLE MOBILE NUMBER + CONTINUE WITH GOOGLE */}
              {step === 'phone' && (
                <div className="space-y-4">
                  <h1 className="text-2xl font-extrabold text-slate-900 tracking-tight">
                    Welcome to Slotza
                  </h1>

                  <form onSubmit={handleSendOtp} className="space-y-3.5">
                    <div className="flex items-stretch gap-2.5">
                      <div className="flex items-center gap-1.5 px-3.5 rounded-xl bg-slate-100 border border-slate-200 text-slate-800 shrink-0 select-none">
                        <span className="text-lg leading-none">🇮🇳</span>
                        <ChevronDown className="w-3.5 h-3.5 text-slate-500" />
                      </div>

                      <div className="flex-1 flex items-center rounded-xl border-2 border-slate-900 focus-within:border-emerald-600 bg-white px-3.5 py-3 transition">
                        <span className="text-sm font-bold text-slate-900 mr-2 shrink-0">+91</span>
                        <input
                          type="tel"
                          inputMode="numeric"
                          maxLength={10}
                          required
                          value={phoneDigits}
                          onChange={(e) =>
                            setPhoneDigits(e.target.value.replace(/\D/g, '').slice(0, 10))
                          }
                          placeholder="Mobile number"
                          className="w-full bg-transparent text-sm font-semibold text-slate-900 placeholder:text-slate-400 focus:outline-none"
                        />
                        <UserCheck className="w-4.5 h-4.5 text-emerald-600 shrink-0 ml-1" />
                      </div>
                    </div>

                    <button
                      type="submit"
                      disabled={submitting || phoneDigits.length < 10}
                      className="w-full py-3.5 rounded-xl bg-emerald-600 hover:bg-emerald-700 disabled:opacity-50 text-white font-bold text-sm shadow-sm active:scale-[0.98] transition"
                    >
                      {submitting ? 'Sending OTP...' : 'Continue'}
                    </button>
                  </form>

                  <div className="flex items-center gap-3 py-1">
                    <div className="h-px bg-slate-200 flex-1" />
                    <span className="text-xs font-medium text-slate-400">or</span>
                    <div className="h-px bg-slate-200 flex-1" />
                  </div>

                  <button
                    type="button"
                    onClick={openGoogleAccountPicker}
                    className="w-full py-3.5 rounded-xl bg-slate-100 hover:bg-slate-200/80 text-slate-900 font-semibold text-sm flex items-center justify-center gap-2.5 transition active:scale-[0.99]"
                  >
                    <GoogleLogo className="w-5 h-5" />
                    Continue with Google
                  </button>

                  <div className="text-center pt-1">
                    <button
                      type="button"
                      onClick={() => {
                        setError('');
                        setAuthMode('email');
                      }}
                      className="inline-flex items-center gap-1.5 text-xs font-semibold text-slate-500 hover:text-emerald-700"
                    >
                      <Mail className="w-3.5 h-3.5" /> Sign in with Email &amp; Password
                    </button>
                  </div>
                </div>
              )}

              {/* STEP 2: VERIFY 6-DIGIT OTP */}
              {step === 'otp' && (
                <div className="space-y-4 pt-2">
                  <div>
                    <h1 className="text-2xl font-black text-slate-900">Verify OTP</h1>
                    <p className="text-xs text-slate-500 mt-1">
                      Enter the 6-digit code sent to{' '}
                      <span className="font-bold text-slate-800">{normalizedPhone}</span>
                      {isExistingUser ? ' (Welcome back!)' : ' (New registration)'}
                    </p>
                  </div>

                  {demoOtpBanner && (
                    <div className="p-3.5 rounded-2xl bg-emerald-600 text-white shadow-md flex items-center justify-between gap-2">
                      <div className="flex items-start gap-2.5">
                        <MessageSquareText className="w-5 h-5 shrink-0 mt-0.5 text-emerald-100" />
                        <div>
                          <div className="text-[11px] font-semibold text-emerald-100">
                            Slotza Instant OTP (Prototype Mode)
                          </div>
                          <div className="text-base font-black tracking-widest mt-0.5">
                            {demoOtpBanner}
                          </div>
                        </div>
                      </div>
                      <button
                        type="button"
                        onClick={autoFillDemoOtp}
                        className="px-3 py-1.5 rounded-xl bg-white text-emerald-800 text-xs font-extrabold shrink-0 active:scale-95 transition"
                      >
                        Auto-fill
                      </button>
                    </div>
                  )}

                  <form onSubmit={handleVerifyOtp} className="space-y-4">
                    <div className="grid grid-cols-6 gap-2">
                      {otpDigits.map((digit, idx) => (
                        <input
                          key={idx}
                          ref={(el) => {
                            otpInputRefs.current[idx] = el;
                          }}
                          type="tel"
                          inputMode="numeric"
                          maxLength={6}
                          value={digit}
                          onChange={(e) => handleOtpChange(idx, e.target.value)}
                          onKeyDown={(e) => handleOtpKeyDown(idx, e)}
                          className="h-12 text-center text-lg font-black rounded-xl border-2 border-slate-200 focus:border-emerald-600 focus:outline-none bg-slate-50 text-slate-900"
                          aria-label={`OTP digit ${idx + 1}`}
                        />
                      ))}
                    </div>

                    <button
                      type="submit"
                      disabled={submitting || otpDigits.join('').length < 6}
                      className="w-full py-3.5 rounded-xl bg-emerald-600 hover:bg-emerald-700 disabled:opacity-50 text-white font-extrabold text-sm flex items-center justify-center gap-2 transition"
                    >
                      <ShieldCheck className="w-4 h-4" />
                      {submitting ? 'Verifying...' : 'Verify & Continue'}
                    </button>

                    <div className="flex items-center justify-between text-xs pt-1">
                      <span className="text-slate-500">
                        {resendTimer > 0 ? `Resend in ${resendTimer}s` : "Didn't receive OTP?"}
                      </span>
                      <button
                        type="button"
                        disabled={resendTimer > 0 || submitting}
                        onClick={() => handleSendOtp(null, phoneDigits)}
                        className="font-bold text-emerald-700 disabled:text-slate-400"
                      >
                        Resend OTP
                      </button>
                    </div>
                  </form>
                </div>
              )}

              {/* STEP 3: NEW USER PROFILE & ROLE COMPLETION (OTP OR GOOGLE) */}
              {step === 'profile' && (
                <div className="space-y-4 pt-2">
                  <div>
                    <span className="inline-block px-2.5 py-0.5 rounded-full bg-emerald-100 text-emerald-800 text-[11px] font-bold mb-1.5">
                      {registrationKind === 'google'
                        ? `Google Account Verified ✓`
                        : 'Phone Verified ✓'}
                    </span>
                    <h1 className="text-2xl font-black text-slate-900">Complete your profile</h1>
                    <p className="text-xs text-slate-500 mt-0.5">
                      Set up your Slotza account for{' '}
                      {registrationKind === 'google' ? selectedGoogleEmail : normalizedPhone}.
                    </p>
                  </div>

                  <form onSubmit={handleCompleteProfile} className="space-y-4">
                    <div>
                      <label className="block text-xs font-bold text-slate-700 mb-1.5">
                        I want to use Slotza as:
                      </label>
                      <div className="grid grid-cols-2 gap-2.5">
                        <button
                          type="button"
                          onClick={() => setProfileForm({ ...profileForm, role: 'customer' })}
                          className={`p-3 rounded-xl border-2 text-left transition ${
                            profileForm.role === 'customer'
                              ? 'bg-emerald-50 border-emerald-600'
                              : 'border-slate-200'
                          }`}
                        >
                          <Car className="w-5 h-5 text-emerald-600 mb-1" />
                          <div className="text-xs font-extrabold text-slate-900">Driver</div>
                          <div className="text-[10px] text-slate-500">Find &amp; book parking</div>
                        </button>

                        <button
                          type="button"
                          onClick={() => setProfileForm({ ...profileForm, role: 'owner' })}
                          className={`p-3 rounded-xl border-2 text-left transition ${
                            profileForm.role === 'owner'
                              ? 'bg-emerald-50 border-emerald-600'
                              : 'border-slate-200'
                          }`}
                        >
                          <Building2 className="w-5 h-5 text-emerald-600 mb-1" />
                          <div className="text-xs font-extrabold text-slate-900">Parking Owner</div>
                          <div className="text-[10px] text-slate-500">Rent space &amp; earn</div>
                        </button>
                      </div>
                    </div>

                    <div>
                      <label className="block text-xs font-bold text-slate-700 mb-1">Full Name</label>
                      <div className="relative">
                        <User className="w-4 h-4 text-slate-400 absolute left-3.5 top-3" />
                        <input
                          type="text"
                          required
                          autoFocus
                          value={profileForm.name}
                          onChange={(e) => setProfileForm({ ...profileForm, name: e.target.value })}
                          placeholder="Enter your full name"
                          className="w-full pl-10 pr-3 py-2.5 rounded-xl border border-slate-200 text-sm focus:outline-none focus:ring-2 focus:ring-emerald-500"
                        />
                      </div>
                    </div>

                    {profileForm.role === 'customer' && (
                      <div>
                        <label className="block text-xs font-bold text-slate-700 mb-1">
                          Vehicle Number (Optional)
                        </label>
                        <input
                          type="text"
                          value={profileForm.vehicle_number}
                          onChange={(e) =>
                            setProfileForm({
                              ...profileForm,
                              vehicle_number: e.target.value.toUpperCase(),
                            })
                          }
                          placeholder="MH12AB1234"
                          className="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 text-sm focus:outline-none focus:ring-2 focus:ring-emerald-500"
                        />
                      </div>
                    )}

                    <div>
                      <label className="block text-xs font-bold text-slate-700 mb-1">
                        Preferred Language
                      </label>
                      <select
                        value={profileForm.preferred_language}
                        onChange={(e) =>
                          setProfileForm({ ...profileForm, preferred_language: e.target.value })
                        }
                        className="w-full px-3 py-2.5 rounded-xl border border-slate-200 text-sm bg-white"
                      >
                        <option value="en">English</option>
                        <option value="hi">हिन्दी (Hindi)</option>
                        <option value="mr">मराठी (Marathi)</option>
                      </select>
                    </div>

                    <button
                      type="submit"
                      disabled={submitting}
                      className="w-full py-3.5 rounded-xl bg-emerald-600 hover:bg-emerald-700 disabled:opacity-60 text-white font-extrabold text-sm transition"
                    >
                      {submitting ? 'Creating Account...' : 'Create Account & Start'}
                    </button>
                  </form>
                </div>
              )}
            </>
          ) : (
            /* EMAIL + PASSWORD FALLBACK */
            <div className="space-y-4 pt-2">
              <div>
                <h1 className="text-xl font-extrabold text-slate-900">Sign in with Email</h1>
                <p className="text-xs text-slate-500">Use your registered email and password</p>
              </div>

              <form onSubmit={handleEmailSubmit} className="space-y-4">
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1.5">Email</label>
                  <div className="relative">
                    <Mail className="w-4 h-4 text-slate-400 absolute left-3.5 top-3.5" />
                    <input
                      type="email"
                      required
                      value={email}
                      onChange={(e) => setEmail(e.target.value)}
                      placeholder="you@example.com"
                      className="w-full pl-10 pr-3.5 py-2.5 rounded-xl border border-slate-200 text-sm focus:outline-none focus:ring-2 focus:ring-emerald-500"
                    />
                  </div>
                </div>

                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1.5">Password</label>
                  <div className="relative">
                    <Lock className="w-4 h-4 text-slate-400 absolute left-3.5 top-3.5" />
                    <input
                      type="password"
                      required
                      value={password}
                      onChange={(e) => setPassword(e.target.value)}
                      placeholder="••••••••"
                      className="w-full pl-10 pr-3.5 py-2.5 rounded-xl border border-slate-200 text-sm focus:outline-none focus:ring-2 focus:ring-emerald-500"
                    />
                  </div>
                </div>

                <button
                  type="submit"
                  disabled={submitting}
                  className="w-full py-3 rounded-xl bg-emerald-600 hover:bg-emerald-700 disabled:opacity-60 text-white font-bold text-sm"
                >
                  {submitting ? 'Signing in...' : 'Sign In'}
                </button>
              </form>

              <button
                type="button"
                onClick={() => {
                  setError('');
                  setAuthMode('mobile');
                  setStep('phone');
                }}
                className="w-full py-3 rounded-xl bg-slate-100 text-slate-800 text-xs font-bold flex items-center justify-center gap-1.5"
              >
                <Phone className="w-3.5 h-3.5" /> Back to Mobile Number &amp; OTP
              </button>

              <p className="text-center text-xs text-slate-500">
                Need email registration?{' '}
                <Link to="/role-select" className="font-bold text-emerald-700 hover:underline">
                  Create account
                </Link>
              </p>
            </div>
          )}
        </div>

        {/* Consent Note at Bottom */}
        {authMode === 'mobile' && step === 'phone' && (
          <p className="text-[11px] text-slate-500 leading-relaxed pt-4">
            By proceeding, you consent to receive a verification OTP inside Slotza or sign in with
            your Google Gmail account.
          </p>
        )}
      </div>

      {/* GOOGLE ACCOUNT CHOOSER BOTTOM SHEET / MODAL */}
      {showGoogleModal && (
        <div className="fixed inset-0 z-50 bg-slate-900/50 backdrop-blur-xs flex items-end sm:items-center justify-center p-0 sm:p-4">
          <div className="w-full max-w-[420px] bg-white rounded-t-3xl sm:rounded-3xl p-5 shadow-2xl space-y-4">
            <div className="flex items-center justify-between">
              <div className="flex items-center gap-2.5">
                <GoogleLogo className="w-6 h-6" />
                <div>
                  <h2 className="text-base font-extrabold text-slate-900">Choose a Google account</h2>
                  <p className="text-[11px] text-slate-500">to continue to Slotza</p>
                </div>
              </div>
              <button
                type="button"
                onClick={() => setShowGoogleModal(false)}
                className="w-8 h-8 rounded-full bg-slate-100 flex items-center justify-center text-slate-600"
                aria-label="Close Google chooser"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            {error && (
              <div className="p-2.5 rounded-xl bg-rose-50 border border-rose-200 text-xs text-rose-800 font-medium">
                {error}
              </div>
            )}

            {savedGoogleAccounts.length > 0 && (
              <div className="space-y-2">
                {savedGoogleAccounts.map((acct) => (
                  <button
                    key={acct.email}
                    type="button"
                    disabled={submitting}
                    onClick={() => handleSelectGoogleAccount(acct.email, acct.name)}
                    className="w-full p-3 rounded-2xl border border-slate-200 hover:border-emerald-500 hover:bg-emerald-50/40 flex items-center gap-3 text-left transition"
                  >
                    <div className="w-10 h-10 rounded-full bg-emerald-600 text-white font-extrabold text-sm flex items-center justify-center shrink-0">
                      {acct.name?.[0]?.toUpperCase() || acct.email[0].toUpperCase()}
                    </div>
                    <div className="min-w-0 flex-1">
                      <div className="text-sm font-bold text-slate-900 truncate">{acct.name}</div>
                      <div className="text-xs text-slate-500 truncate">{acct.email}</div>
                    </div>
                  </button>
                ))}
              </div>
            )}

            {!addingGoogleAccount ? (
              <button
                type="button"
                onClick={() => setAddingGoogleAccount(true)}
                className="w-full p-3 rounded-2xl border border-dashed border-slate-300 text-xs font-bold text-slate-700 flex items-center justify-center gap-2 hover:bg-slate-50"
              >
                <Plus className="w-4 h-4" /> Use another Gmail account
              </button>
            ) : (
              <form
                onSubmit={(e) => {
                  e.preventDefault();
                  handleSelectGoogleAccount(googleEmailInput, googleNameInput);
                }}
                className="space-y-3 p-3.5 rounded-2xl bg-slate-50 border border-slate-200"
              >
                <div>
                  <label className="block text-[11px] font-bold text-slate-700 mb-1">
                    Gmail Address
                  </label>
                  <input
                    type="email"
                    required
                    autoFocus
                    value={googleEmailInput}
                    onChange={(e) => setGoogleEmailInput(e.target.value)}
                    placeholder="yourname@gmail.com"
                    className="w-full px-3 py-2.5 rounded-xl bg-white border border-slate-200 text-sm focus:outline-none focus:ring-2 focus:ring-emerald-500"
                  />
                </div>
                <div>
                  <label className="block text-[11px] font-bold text-slate-700 mb-1">
                    Account Display Name
                  </label>
                  <input
                    type="text"
                    value={googleNameInput}
                    onChange={(e) => setGoogleNameInput(e.target.value)}
                    placeholder="Your Full Name"
                    className="w-full px-3 py-2.5 rounded-xl bg-white border border-slate-200 text-sm focus:outline-none focus:ring-2 focus:ring-emerald-500"
                  />
                </div>
                <button
                  type="submit"
                  disabled={submitting}
                  className="w-full py-2.5 rounded-xl bg-emerald-600 hover:bg-emerald-700 disabled:opacity-60 text-white text-xs font-extrabold"
                >
                  {submitting ? 'Signing in...' : 'Continue with this Gmail'}
                </button>
              </form>
            )}

            <p className="text-[10px] text-slate-400 text-center">
              Built-in Gmail Account Picker (supports live Google OAuth when Google Client ID is configured).
            </p>
          </div>
        </div>
      )}
    </div>
  );
}
