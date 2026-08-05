import { UserModel } from '../models/UserModel';

// 全局状态管理
export class GlobalState {
  private static instance: GlobalState;
  
  // 当前登录用户
  private _currentUser: UserModel | null = null;
  // 用户状态变化监听器
  private userListeners: (() => void)[] = [];
  
  private constructor() {}
  
  static getInstance(): GlobalState {
    if (!GlobalState.instance) {
      GlobalState.instance = new GlobalState();
    }
    return GlobalState.instance;
  }
  
  // 获取当前用户
  get currentUser(): UserModel | null {
    return this._currentUser;
  }
  
  // 设置当前用户
  set currentUser(user: UserModel | null) {
    this._currentUser = user;
    this.notifyUserChange();
  }
  
  // 是否已登录
  get isLoggedIn(): boolean {
    return this._currentUser !== null;
  }
  
  // 添加用户状态监听
  addUserListener(listener: () => void): void {
    this.userListeners.push(listener);
  }
  
  // 移除用户状态监听
  removeUserListener(listener: () => void): void {
    const index = this.userListeners.indexOf(listener);
    if (index > -1) {
      this.userListeners.splice(index, 1);
    }
  }
  
  // 通知用户状态变化
  private notifyUserChange(): void {
    this.userListeners.forEach(listener => {
      listener();
    });
  }
}
