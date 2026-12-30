// Luz de las copas, comun a las ramillas y a los arboles lejanos: difusa con borde suave y sombra propia segun la oclusion,
// luz que atraviesa la hoja y la que rebota dentro de la copa (sin mapa de sombras: es la que evita los huecos negros a contraluz).
varying float oc;                  // oclusion de la copa (0-1)
void light() {
	float nl = dot(NORMAL, LIGHT), con = max(dot(VIEW, -LIGHT), 0.0); vec3 l = LIGHT_COLOR / PI;
	float dir = max(nl + 0.22, 0.0) * 0.80 * mix(0.25, 1.0, smoothstep(0.15, 0.80, oc)), at = ATTENUATION;
#ifdef LEJANO
	at *= smoothstep(-0.20, 0.50, nl);
#endif
	DIFFUSE_LIGHT += l * (at * (vec3(dir) + vec3(1.0, 1.0, 0.45) * (max(-nl, 0.0) * 0.34 + con * con * con * 0.42) * mix(0.35, 1.0, oc)) + vec3(0.90, 1.0, 0.70) * mix(0.050, 0.105, oc) * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION));
	vec3 h = normalize(LIGHT + VIEW); SPECULAR_LIGHT += l * at * max(nl, 0.0) * oc * pow(max(dot(NORMAL, h), 0.0), 18.0) * 0.05;   // brillo ceroso de la encina
}