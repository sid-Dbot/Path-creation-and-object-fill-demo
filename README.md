# technical_task_app

App showing Path Extrapolation

## Setup

Flutter version - 3.41.4
Dart version - 3.11.1

### Design Decisions

- For Reduction Step
        - Used Simple Line Regression to calculate Best-Fit line as it provides stable data.
        - Orthogonal Projection is used because of it ease of use with Simple Line Regression formula.
- For drawing the path
        - Catmull-Rom Spline formula is used because it is an interpolating spline which produces smooth curves.


#### Handled Cases

- Straight Path: When aligning the points in a straight horizontal line, circles are still uniformly distributed.The edge clipping is also working.
- Vertical Path: In this test , the circles are also uniformly distributed but the last circle seem to disapper during clipping.
- Curved Path: The path curves very smoothly and the circles are also well packed. The edge clipping seems to work depending on the direction of the curve.
- Circular Path: Can't make perfect circular path. The circle disapper during edge clipping.



