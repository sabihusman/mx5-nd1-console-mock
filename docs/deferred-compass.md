# Deferred compass — retained for a later release

Status: shelved at the user’s request. No compass is displayed or selectable in the current mockup. The Driving upper-left auxiliary position now belongs to Trip Summary. Preserve this design as an optional future gauge, not a current build requirement.

Retain the Luce-style ivory degree ring, degree graduations, black center, fixed silver reference bar, red north needle/hub and angular sector. The previous enlarged compass screenshot in the handoff is a deferred design reference only.

A future implementation must resolve phone orientation versus vehicle direction. A phone may be mounted at an angle facing the driver, so phone heading must not be presented as vehicle heading without a validated mounting calibration/offset and coordinate-frame transform. Include orientation changes, mounting changes, heading reference, accuracy, unavailable/stale readings, calibration reset and persistence in that future design. The current mockup requests no heading/location permission and implements no compass offset or vehicle-heading inference.

Shortest-route smoothing, north wrap and unknown-versus-zero rules remain useful future behavior. The retained pure heading helper tests cover these deferred utilities; they do not signify an active compass feature.

Archived SVG renderer from revision 12 (not invoked by the current mockup):

```javascript
function compassDial(){
 let card='';for(let a=0;a<360;a++)card+=line(a,a%30===0?135:a%5===0?140:143,148,C.dark,a%30===0?1.5:a%5===0?.8:.4);
 for(let a=0;a<360;a+=30){const label=({0:'N',90:'E',180:'S',270:'W'})[a]??String(a),q=polar(119,a),size=a%90===0?32:19;card+=text(q.x,q.y+size*.34,label,size,C.dark,`transform="rotate(${a} ${q.x} ${q.y})" font-weight="500"`)}
 const face=`<defs><linearGradient id="compass-metal" x1="0" x2="1"><stop stop-color="#656968"/><stop offset=".4" stop-color="#cbcecb"/><stop offset="1" stop-color="#777c7a"/></linearGradient><radialGradient id="compass-hub" cx=".35" cy=".3"><stop stop-color="#ee8874"/><stop offset=".6" stop-color="#bc3c2c"/><stop offset="1" stop-color="#7f211b"/></radialGradient></defs><circle cx="150" cy="150" r="149" fill="#cacaca"/><g id="compass-card">${card}</g><circle cx="150" cy="150" r="78" fill="#030505"/><path id="compass-sector" fill="#b72824" opacity=".26" d=""/><g id="compass-reference"><path d="M145 24Q150 17 155 24L155 135A16 16 0 0 1 155 165L155 234Q150 241 145 234L145 165A16 16 0 0 1 145 135Z" fill="url(#compass-metal)" stroke="#666b68" stroke-width=".6"/><path d="M150 26V44M150 214V231" stroke="#ca4e41" stroke-width="4" stroke-linecap="round"/></g><g id="compass-index"><path d="M146.5 185L147 28Q150 22 153 28L153.5 185Q150 190 146.5 185Z" fill="#c74635"/><circle cx="150" cy="150" r="10" fill="url(#compass-hub)" stroke="#d86b57" stroke-width="1"/></g>`+text(150,164,'—',39,C.ink,'id="compass-value" opacity="0"');
 return gauge('Compass heading',face,'mini-dial mini-compass');
}
```
