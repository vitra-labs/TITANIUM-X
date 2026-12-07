# GPU and rendering analysis

The current UI uses native SwiftUI materials/Glass helpers, gradients, rounded surfaces and selection transitions. No custom Metal renderer is present in the inspected app architecture. The interface contains multiple custom SwiftUI views; rendering cost, offscreen compositing, frame pacing, and GPU utilization have not been measured because Instruments access is blocked.

Do not remove effects or claim GPU gains without a SwiftUI/Metal trace and a repeatable interaction workload. Reduce Motion is consulted in navigation transitions; Reduce Transparency needs review.
