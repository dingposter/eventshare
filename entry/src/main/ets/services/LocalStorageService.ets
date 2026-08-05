import preferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import { UserModel, FriendRelationModel, ActivityModel, PrivateMessageModel, GroupMessageModel } from '../models/UserModel';

// 本地存储服务
export class LocalStorageService {
  private static instance: LocalStorageService | null = null;
  private preferences: preferences.Preferences | null = null;
  private static appContext: common.UIAbilityContext | null = null;
  
  private constructor() {}
  
  // 设置全局context（在EntryAbility中调用）
  static setContext(context: common.UIAbilityContext): void {
    LocalStorageService.appContext = context;
  }
  
  static async getInstance(): Promise<LocalStorageService> {
    if (!LocalStorageService.instance) {
      LocalStorageService.instance = new LocalStorageService();
      await LocalStorageService.instance.init();
    }
    return LocalStorageService.instance;
  }
  
  private async init(): Promise<void> {
    try {
      if (!LocalStorageService.appContext) {
        // 尝试从当前上下文获取
        LocalStorageService.appContext = getContext(this) as common.UIAbilityContext;
      }
      console.info('LocalStorageService init with context');
      this.preferences = await preferences.getPreferences(LocalStorageService.appContext, 'kliw_data');
      console.info('LocalStorageService preferences initialized');
    } catch (error) {
      console.error('LocalStorageService init error:', error);
    }
  }
  
  // ========== 用户相关 ==========
  
  // 保存所有用户列表
  async saveAllUsers(users: UserModel[]): Promise<void> {
    if (!this.preferences) {
      console.error('preferences is null');
      return;
    }
    await this.preferences.put('all_users', JSON.stringify(users));
    await this.preferences.flush();
  }
  
  // 获取所有用户列表
  async getAllUsers(): Promise<UserModel[]> {
    if (!this.preferences) return [];
    const data = await this.preferences.get('all_users', '[]');
    return JSON.parse(data as string);
  }
  
  // 保存当前登录用户
  async saveCurrentUser(user: UserModel | null): Promise<void> {
    if (!this.preferences) return;
    await this.preferences.put('current_user', user ? JSON.stringify(user) : '');
    await this.preferences.flush();
  }
  
  // 获取当前登录用户
  async getCurrentUser(): Promise<UserModel | null> {
    if (!this.preferences) return null;
    const data = await this.preferences.get('current_user', '');
    if (!data || data === '') {
      return null;
    }
    return JSON.parse(data as string);
  }
  
  // ========== 好友关系相关 ==========
  
  async saveFriendRelations(relations: FriendRelationModel[]): Promise<void> {
    if (!this.preferences) return;
    await this.preferences.put('friend_relations', JSON.stringify(relations));
    await this.preferences.flush();
  }
  
  async getFriendRelations(): Promise<FriendRelationModel[]> {
    if (!this.preferences) return [];
    const data = await this.preferences.get('friend_relations', '[]');
    return JSON.parse(data as string);
  }
  
  // ========== 活动相关 ==========
  
  async saveActivities(activities: ActivityModel[]): Promise<void> {
    if (!this.preferences) return;
    await this.preferences.put('activities', JSON.stringify(activities));
    await this.preferences.flush();
  }
  
  async getActivities(): Promise<ActivityModel[]> {
    if (!this.preferences) return [];
    const data = await this.preferences.get('activities', '[]');
    return JSON.parse(data as string);
  }
  
  // ========== 私聊消息相关 ==========
  
  async savePrivateMessages(messages: PrivateMessageModel[]): Promise<void> {
    if (!this.preferences) return;
    await this.preferences.put('private_messages', JSON.stringify(messages));
    await this.preferences.flush();
  }
  
  async getPrivateMessages(): Promise<PrivateMessageModel[]> {
    if (!this.preferences) return [];
    const data = await this.preferences.get('private_messages', '[]');
    return JSON.parse(data as string);
  }
  
  // ========== 群聊消息相关 ==========
  
  async saveGroupMessages(messages: GroupMessageModel[]): Promise<void> {
    if (!this.preferences) return;
    await this.preferences.put('group_messages', JSON.stringify(messages));
    await this.preferences.flush();
  }
  
  async getGroupMessages(): Promise<GroupMessageModel[]> {
    if (!this.preferences) return [];
    const data = await this.preferences.get('group_messages', '[]');
    return JSON.parse(data as string);
  }
  
  // 清空当前用户登录状态
  async clearCurrentUser(): Promise<void> {
    await this.saveCurrentUser(null);
  }
}
