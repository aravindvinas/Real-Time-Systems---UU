
with Ada.Text_IO;    use Ada.Text_IO;
with Ada.Real_Time;  use Ada.Real_Time;
with System;

with Webots_API;     use Webots_API;

package body Tasks is

   -- DATA TYPES

   type Motor_Command is record
      Left_Speed  : Integer;
      Right_Speed : Integer;
   end record;

   type Ground_Values is record
      Left_Value   : Integer;
      Center_Value : Integer;
      Right_Value  : Integer;
   end record;

   -- PROTECTED OBJECT FOR COMMUNICATION

   protected SharedData is

      procedure Set_Line_Command
        (Left_Speed, Right_Speed : Integer);

      procedure Set_Ground_Values
        (Left_Value, Center_Value, Right_Value : Integer);

      procedure Set_Distance_Value (Value : Integer);

      procedure Set_Speed_Factor (Value : Integer);

      function Get_Line_Command return Motor_Command;

      function Get_Ground_Values return Ground_Values;

      function Get_Distance_Value return Integer;

      function Get_Speed_Factor return Integer;

   private

      pragma Priority (System.Priority'Last - 1);

      Stored_Line_Command : Motor_Command :=
        (Left_Speed => 0, Right_Speed => 0);

      Stored_Ground_Values : Ground_Values :=
        (Left_Value => 0,
         Center_Value => 0,
         Right_Value => 0);

      Stored_Distance : Integer := 0;

      -- 1000 means normal speed.
      -- 0 means stopped.
      Stored_Speed_Factor : Integer := 1000;

   end SharedData;


   protected body SharedData is

      procedure Set_Line_Command
        (Left_Speed, Right_Speed : Integer) is
      begin
         Stored_Line_Command :=
           (Left_Speed => Left_Speed,
            Right_Speed => Right_Speed);
      end Set_Line_Command;


      procedure Set_Ground_Values
        (Left_Value, Center_Value, Right_Value : Integer) is
      begin
         Stored_Ground_Values :=
           (Left_Value => Left_Value,
            Center_Value => Center_Value,
            Right_Value => Right_Value);
      end Set_Ground_Values;


      procedure Set_Distance_Value (Value : Integer) is
      begin
         Stored_Distance := Value;
      end Set_Distance_Value;


      procedure Set_Speed_Factor (Value : Integer) is
      begin
         if Value < 0 then
            Stored_Speed_Factor := 0;

         elsif Value > 1000 then
            Stored_Speed_Factor := 1000;

         else
            Stored_Speed_Factor := Value;
         end if;
      end Set_Speed_Factor;


      function Get_Line_Command return Motor_Command is
      begin
         return Stored_Line_Command;
      end Get_Line_Command;


      function Get_Ground_Values return Ground_Values is
      begin
         return Stored_Ground_Values;
      end Get_Ground_Values;


      function Get_Distance_Value return Integer is
      begin
         return Stored_Distance;
      end Get_Distance_Value;


      function Get_Speed_Factor return Integer is
      begin
         return Stored_Speed_Factor;
      end Get_Speed_Factor;

   end SharedData;

   -- TASK DECLARATIONS AND PRIORITIES

   task MotorControlTask is
      pragma Priority (System.Priority'Last - 1);
   end MotorControlTask;


   task LineFollowingTask is
      pragma Priority (System.Priority'Last - 2);
   end LineFollowingTask;


   task DistanceTask is
      pragma Priority (System.Priority'Last - 2);
   end DistanceTask;


   task DisplayTask is
      pragma Priority (System.Priority'First + 1);
   end DisplayTask;


   -- TASK 1: LINE FOLLOWING

   task body LineFollowingTask is

      Line_Threshold : constant Integer := 574;

      Base_Speed : constant Integer := 280;

      Turn_Speed : constant Integer := 160;

      Search_Speed : constant Integer := 120;

      Left_Value   : Integer;
      Center_Value : Integer;
      Right_Value  : Integer;

      Left_Black   : Boolean;
      Center_Black : Boolean;
      Right_Black  : Boolean;

      -- -1 = last detected direction was left
      --  1 = last detected direction was right
      --  0 = no previous direction
      Last_Direction : Integer := 0;

      Command_Left  : Integer;
      Command_Right : Integer;

      Next_Release : Time := Clock;

   begin

      Put_Line ("Line Following Task started.");

      loop

         exit when simulation_stopped;

         -- Read the three ground-facing sensors.
         Left_Value   := read_light_sensor(LS1);
         Center_Value := read_light_sensor(LS2);
         Right_Value  := read_light_sensor(LS3);

         -- Determine whether each sensor sees black.
         Left_Black   := Left_Value < Line_Threshold;
         Center_Black := Center_Value < Line_Threshold;
         Right_Black  := Right_Value < Line_Threshold;

         -- Save readings for DisplayTask.
         SharedData.Set_Ground_Values
           (Left_Value, Center_Value, Right_Value);

         -- Calculate steering command.

         if Left_Black and not Right_Black then

            -- Line is detected towards the left.
            Command_Left  := Turn_Speed;
            Command_Right := Base_Speed;

            Last_Direction := -1;


         elsif Right_Black and not Left_Black then

            -- Line is detected towards the right.
            Command_Left  := Base_Speed;
            Command_Right := Turn_Speed;

            Last_Direction := 1;


         elsif Center_Black or
               (Left_Black and Right_Black) then

            -- Line is centred or all sensors detect black.
            Command_Left  := Base_Speed;
            Command_Right := Base_Speed;


         else

            -- No sensor currently sees black.
            -- Search in the last known direction.

            if Last_Direction = -1 then

               Command_Left  := Search_Speed;
               Command_Right := Base_Speed;

            elsif Last_Direction = 1 then

               Command_Left  := Base_Speed;
               Command_Right := Search_Speed;

            else

               Command_Left  := Base_Speed;
               Command_Right := Base_Speed;

            end if;

         end if;

         -- Send steering information to MotorControlTask.
         SharedData.Set_Line_Command
           (Command_Left, Command_Right);

         -- Execute periodically every 20 ms.
         Next_Release :=
           Next_Release + Milliseconds(20);

         delay until Next_Release;

      end loop;

      Put_Line ("Line Following Task stopped.");

   end LineFollowingTask;

   -- TASK 2: DISTANCE SENSOR

   task body DistanceTask is

      Distance_Value : Integer;

      Next_Release : Time := Clock;

   begin

      Put_Line ("Distance Task started.");

      loop

         exit when simulation_stopped;

         -- Read the available proximity sensor.
         Distance_Value := read_distance_sensor;

         -- Store the reading for DisplayTask.
         SharedData.Set_Distance_Value(Distance_Value);

         
-- Convert proximity reading into a speed factor.
-- A larger reading indicates a closer obstacle.

if Distance_Value <= 100 then

   -- No obstacle nearby: normal speed.
   SharedData.Set_Speed_Factor(1000);

elsif Distance_Value >= 300 then

   -- Obstacle is very close: stop.
   SharedData.Set_Speed_Factor(0);

else

   -- Gradually reduce speed as the obstacle approaches.
   declare
      New_Speed_Factor : Integer;
   begin

      New_Speed_Factor :=
        1000 - ((Distance_Value - 100) * 5);

      SharedData.Set_Speed_Factor(New_Speed_Factor);

   end;

end if;


         -- Execute periodically every 50 ms.
         Next_Release :=
           Next_Release + Milliseconds(50);

         delay until Next_Release;

      end loop;

      Put_Line ("Distance Task stopped.");

   end DistanceTask;

   -- TASK 3: MOTOR CONTROL

   task body MotorControlTask is

      Command : Motor_Command;

      Speed_Factor : Integer;

      Left_Output  : Integer;
      Right_Output : Integer;

      Next_Release : Time := Clock;

   begin

      Put_Line ("Motor Control Task started.");

      loop

         exit when simulation_stopped;

         -- Retrieve the latest line-following command.
         Command := SharedData.Get_Line_Command;

         -- Retrieve the permitted speed factor.
         Speed_Factor := SharedData.Get_Speed_Factor;

         -- Combine steering and speed restriction.
         Left_Output :=
           (Command.Left_Speed * Speed_Factor) / 1000;

         Right_Output :=
           (Command.Right_Speed * Speed_Factor) / 1000;

         -- Apply motor commands.
         set_motor_speed(LeftMotor, Left_Output);

         set_motor_speed(RightMotor, Right_Output);

         -- Execute periodically every 10 ms.
         Next_Release :=
           Next_Release + Milliseconds(10);

         delay until Next_Release;

      end loop;

      -- Stop motors when simulation stops.
      set_motor_speed(LeftMotor, 0);
      set_motor_speed(RightMotor, 0);

      Put_Line ("Motor Control Task stopped.");

   end MotorControlTask;


   -- TASK 4: DISPLAY

   task body DisplayTask is

      Ground : Ground_Values;

      Distance_Value : Integer;

      Speed_Factor : Integer;

      Next_Release : Time := Clock;

   begin

      Put_Line ("Display Task started.");

      loop

         exit when simulation_stopped;

         -- Read the latest shared sensor values.
         Ground := SharedData.Get_Ground_Values;

         Distance_Value :=
           SharedData.Get_Distance_Value;

         Speed_Factor :=
           SharedData.Get_Speed_Factor;

         -- Display current readings.
         Put_Line
           ("LS1 =" & Integer'Image(Ground.Left_Value) &
            " | LS2 =" & Integer'Image(Ground.Center_Value) &
            " | LS3 =" & Integer'Image(Ground.Right_Value) &
            " | Distance =" & Integer'Image(Distance_Value) &
            " | Speed Factor =" & Integer'Image(Speed_Factor));

         -- Display every 250 ms.
         Next_Release :=
           Next_Release + Milliseconds(250);

         delay until Next_Release;

      end loop;

      Put_Line ("Display Task stopped.");

   end DisplayTask;

   -- BACKGROUND PROCEDURE

   procedure Background is
   begin

      while not simulation_stopped loop
         delay 0.25;
      end loop;

   end Background;


end Tasks;
