export interface ApiResponse<T> {
  success: boolean;
  data?: T;
  errorCode?: string;
  message?: string;
}

export interface UserDto {
  id: string;
  fullName: string;
  email: string;
  phoneNumber: string;
  role: 'Customer' | 'Staff' | 'Admin';
  preferredLanguage: string;
  isActive: boolean;
  createdAt: string;
  lastLoginAt?: string;
  requestsCount?: number;
  favoritesCount?: number;
}

export interface AuthResponse {
  accessToken: string;
  expiresAt: string;
  user: UserDto;
}

export interface DailyUsageStat {
  date: string;
  apiCalls: number;
  requests: number;
  carViews: number;
}

export interface RequestStatusCount {
  status: string;
  count: number;
}

export interface DashboardStats {
  totalUsers: number;
  totalCarsViewedOrCurated: number;
  featuredCarsCount: number;
  hiddenCarsCount: number;
  totalFavorites: number;
  totalRequests: number;
  newRequests: number;
  activeConversations: number;
  apiRequestsToday: number;
  lastKnownRemainingQuota?: number;
  lastKnownQuotaLimit?: number;
  activeProvider: string;
  isApiKeyConfigured: boolean;
  lastSyncAt?: string;
  cacheEntriesCount: number;
  cacheTotalHits: number;
  usageLast7Days: DailyUsageStat[];
  requestsByStatus: RequestStatusCount[];
}

export interface CarSummary {
  id: string;
  provider: string;
  title: string;
  brand: string;
  model: string;
  year?: number;
  priceKrw?: number;
  priceEur?: number;
  priceUsd?: number;
  mileageKm?: number;
  fuelType?: string;
  transmission?: string;
  thumbnailUrl?: string;
  isFeatured: boolean;
  isSuggested: boolean;
  isHidden: boolean;
  viewCount: number;
  listingUrl?: string;
}

export interface CarSearchResult {
  total: number;
  page: number;
  count: number;
  results: CarSummary[];
  provider: string;
  fromCache: boolean;
  isStale: boolean;
  lastUpdatedAt: string;
  remainingDailyQuota?: number;
  notice?: string;
}

export interface CarCuration {
  id: string;
  externalCarId: string;
  provider: string;
  isFeatured: boolean;
  isSuggested: boolean;
  isHidden: boolean;
  displayOrder: number;
  customNote?: string;
  viewCount: number;
  cachedTitle?: string;
  cachedBrand?: string;
  cachedYear?: number;
  cachedPriceKrw?: number;
  cachedThumbnailUrl?: string;
  updatedAt: string;
}

export interface CarRequestDto {
  id: string;
  userId: string;
  customerName: string;
  customerEmail: string;
  externalCarId: string;
  provider: string;
  carTitle: string;
  brand: string;
  model: string;
  year?: number;
  priceKrw?: number;
  priceEur?: number;
  listingUrl?: string;
  thumbnailUrl?: string;
  customerNote?: string;
  customerPhone?: string;
  deliveryCity?: string;
  status: number;
  statusName: string;
  adminNote?: string;
  quotedPriceUsd?: number;
  assignedStaffId?: string;
  assignedStaffName?: string;
  createdAt: string;
  updatedAt: string;
}

export interface ChatConversation {
  id: string;
  customerId: string;
  customerName: string;
  customerEmail: string;
  carRequestId?: string;
  externalCarId?: string;
  carTitle?: string;
  assignedStaffId?: string;
  assignedStaffName?: string;
  lastMessagePreview?: string;
  lastMessageAt: string;
  unreadByCustomerCount: number;
  unreadByStaffCount: number;
  isClosed: boolean;
}

export interface ChatMessage {
  id: string;
  conversationId: string;
  senderId: string;
  senderName: string;
  senderRole: string;
  messageType: number; // 0=Text, 1=Image, 2=System
  content: string;
  imageUrl?: string;
  isRead: boolean;
  readAt?: string;
  createdAt: string;
}

export interface AppSetting {
  key: string;
  value: string;
  isSecret: boolean;
  hasValue: boolean;
  description: string;
  updatedAt: string;
}

export interface ProviderStatus {
  activeProvider: string;
  isApiKeyConfigured: boolean;
  baseUrl: string;
  requestsToday: number;
  remainingQuota?: number;
  quotaLimit?: number;
  quotaReset?: string;
  lastError?: string;
  lastSuccessAt?: string;
  cacheEntries: number;
}
