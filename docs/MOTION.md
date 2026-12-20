# Motion system

Use `T.ms` for ordinary feedback, `T.fast` for menu and press feedback, `T.pageMs` for navigation and `T.graphMs` for inspector and timeline motion. Values follow the global speed. Reduced Motion and disabled animations collapse these intervals. The only continuous effects are the busy bar and a visible working agent light. Both stop in reduced mode. Theme transitions interpolate semantic colors. Graph selection animates a single canvas parameter and keeps viewport culling.

## Welcome

A finite, frame-driven Qt Quick clock controls the whole SVG and graph reveal. The unwrapped angle goes from −90° to −372° and settles at −360°. A quintic easing curve gives zero velocity and acceleration at the joins. After 1450 ms each half draws inward using the reversed Foundation curves. A partial cubic uses de Casteljau subdivision. The node radius depends on the distance behind the stroke tip. The canvas only needs repaints on convergence, resize or palette changes. The title, slogan, actions, recent list, secondary controls, settings and version follow in sequence. Escape and navigation settle the scene. Preview explicitly restarts it. Reduced motion uses a 150 ms fade with no rotation.
