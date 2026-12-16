import React from "react";
import { Composition, Still } from "remotion";
import { FPS, HEIGHT, WIDTH } from "./lib";
import { ProblemToSolution } from "./ProblemToSolution";
import { IconIntoAction } from "./IconIntoAction";
import { SocialPreview } from "./SocialPreview";

const DURATION = Math.round(14.5 * FPS);

export const Root: React.FC = () => (
  <>
    <Composition id="ProblemToSolution" component={ProblemToSolution}
      durationInFrames={Math.round(15.5 * FPS)} fps={FPS} width={WIDTH} height={HEIGHT} />
    <Composition id="IconIntoAction" component={IconIntoAction}
      durationInFrames={DURATION} fps={FPS} width={WIDTH} height={HEIGHT} />
    <Still id="SocialPreview" component={SocialPreview} width={1280} height={640} />
  </>
);
