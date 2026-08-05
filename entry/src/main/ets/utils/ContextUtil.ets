import common from '@ohos.app.ability.common';

// 获取UIAbilityContext的工具函数
export function getUIAbilityContext(): common.UIAbilityContext {
  return getContext(this) as common.UIAbilityContext;
}
