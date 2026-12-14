export class ThemeSurface {
  background: string; paper: string; ink: string; muted: string;
  accent: string; line: string; soft: string; onAccent: string;
  constructor(background: string, paper: string, ink: string, muted: string,
    accent: string, line: string, soft: string, onAccent: string) {
    this.background=background; this.paper=paper; this.ink=ink; this.muted=muted;
    this.accent=accent; this.line=line; this.soft=soft; this.onAccent=onAccent;
  }
}
export class ThemePalette {
  id: string; name: string; accent: string; soft: string; glow: string; background: string;
  day: ThemeSurface; night: ThemeSurface;
  constructor(id: string, name: string, day: ThemeSurface, night: ThemeSurface) {
    this.id=id; this.name=name; this.day=day; this.night=night;
    this.accent=day.accent; this.soft=day.soft; this.glow=night.accent; this.background=day.background;
  }
}
export const THEMES: ThemePalette[] = [
  new ThemePalette('cream-brown','奶油棕',
    new ThemeSurface('#FFF1DC','#FFFDF5','#5A4032','#79604F','#765443','#E7D6C4','#CBE6E4','#FFFFFF'),
    new ThemeSurface('#25211F','#342C27','#F3E7DA','#C7B5A3','#D7B58F','#514238','#344B48','#30251D')),
  new ThemePalette('rose-gold','玫瑰金',
    new ThemeSurface('#FFF0DB','#FFF8EE','#63373E','#805660','#A95566','#E4C8CE','#D7DFF6','#FFFFFF'),
    new ThemeSurface('#2C2328','#3B2C33','#F8E7E9','#D0ACB8','#D998A8','#63434F','#35415C','#38212A')),
  new ThemePalette('morandi-blue','莫兰迪蓝',
    new ThemeSurface('#FFF2DC','#F2F7FF','#304D66','#4F697D','#466885','#BECFDE','#D5EEDC','#FFFFFF'),
    new ThemeSurface('#1F2832','#2B3845','#E7EFF6','#ACBECE','#9EBAD6','#445A6E','#344D43','#172B3D')),
  new ThemePalette('matcha','抹茶绿',
    new ThemeSurface('#FFF2E4','#F6FBEF','#3D5136','#586C49','#526B3E','#C6D4B7','#F5D5CF','#FFFFFF'),
    new ThemeSurface('#222A21','#303B2D','#EAF1E2','#B7C5AA','#B5C995','#4A5B40','#563C4B','#24301E')),
  new ThemePalette('mist-purple','雾紫',
    new ThemeSurface('#F0EBFF','#FFFAEB','#534263','#705B80','#7B5C98','#D4C2E2','#D2ECDD','#FFFFFF'),
    new ThemeSurface('#29232F','#3A3043','#F1E9F6','#C2ACD1','#C7A8DE','#594367','#515039','#2D2038')),
  new ThemePalette('moon-silver','月光银',
    new ThemeSurface('#E0E3E8','#F8FAFC','#303A47','#566477','#596777','#C3CCD6','#F3DEC6','#FFFFFF'),
    new ThemeSurface('#23272D','#333A43','#EDF1F6','#B8C3D0','#AFBECF','#4A5664','#514239','#222D3A')),
  new ThemePalette('apricot','杏桃',
    new ThemeSurface('#FFE8DC','#FFF9E9','#6C432A','#80583B','#A75D28','#E6C8AD','#D0E7EE','#FFFFFF'),
    new ThemeSurface('#2D261F','#403329','#F9EDDF','#D4B699','#E7B889','#684C35','#344C58','#382617'))
];
export function themeById(id: string): ThemePalette { return THEMES.find((t: ThemePalette) => t.id === id) || THEMES[0]; }
export function themeSurface(palette: ThemePalette, dark: boolean): ThemeSurface { return dark ? palette.night : palette.day; }
export class Appearance {
  themeId: string = 'cream-brown';
  clearGlass: boolean = false;
  reduceMotion: boolean = false;
}

