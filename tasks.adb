
with Ada.Text_IO;    use Ada.Text_IO;
with Ada.Real_Time;  use Ada.Real_Time;
with System;

with Webots_API;     use Webots_API;

package body Tasks is

   --  EVENT DEFINITIONS

   type EventID is
     (Up_Pressed,
      Up_Released,
      Down_Pressed,
      Down_Released,
      Left_Pressed,
      Left_Released,
      Right_Pressed,
      Right_Released,
      Black_Line_Detected,
      White_Line_Detected,
      Shutdown);

   --  PROTECTED EVENT OBJECT

   protected Event is
      entry Wait (ID : out EventID);
      procedure Signal (ID : in EventID);
   private
      pragma Priority (System.Priority'Last - 1);

      Current_ID : EventID := Shutdown;
      Signalled  : Boolean := False;
   end Event;

   protected body Event is

      entry Wait (ID : out EventID) when Signalled is
      begin
         ID := Current_ID;
         Signalled := False;
      end Wait;

      procedure Signal (ID : in EventID) is
      begin
         Current_ID := ID;
         Signalled := True;
      end Signal;

   end Event;

   --  TASK DECLARATIONS

   task EventDispatcherTask is
      pragma Priority (System.Priority'Last - 2);
   end EventDispatcherTask;

   task MotorControlTask is
      pragma Priority (System.Priority'Last - 1);
   end MotorControlTask;

   --  TASK 1: EVENT DISPATCHER

   task body EventDispatcherTask is

      Line_Threshold : constant Integer := 574;

      Previous_Black : Boolean := False;

      Previous_Up    : Boolean := False;
      Previous_Down  : Boolean := False;
      Previous_Left  : Boolean := False;
      Previous_Right : Boolean := False;

      Current_Black : Boolean;
      Current_Up    : Boolean;
      Current_Down  : Boolean;
      Current_Left  : Boolean;
      Current_Right : Boolean;

      Next_Sample : Time := Clock;

   begin

      Put_Line ("Event Dispatcher started.");

      loop

         exit when simulation_stopped;

         -- Read current ground sensor state.
         Current_Black :=
           read_light_sensor(LS2) < Line_Threshold;

         -- Read current keyboard state.
         Current_Up    := button_pressed(UpButton);
         Current_Down  := button_pressed(DownButton);
         Current_Left  := button_pressed(LeftButton);
         Current_Right := button_pressed(RightButton);

         -- Only generate an event when a state changes.
         -- Give line detection first priority.

         if Current_Black /= Previous_Black then

            if Current_Black then
               Event.Signal(Black_Line_Detected);
            else
               Event.Signal(White_Line_Detected);
            end if;

            Previous_Black := Current_Black;

         elsif Current_Up /= Previous_Up then

            Previous_Up := Current_Up;

            if Current_Up then
               Event.Signal(Up_Pressed);
            else
               Event.Signal(Up_Released);
            end if;

         elsif Current_Down /= Previous_Down then

            Previous_Down := Current_Down;

            if Current_Down then
               Event.Signal(Down_Pressed);
            else
               Event.Signal(Down_Released);
            end if;

         elsif Current_Left /= Previous_Left then

            Previous_Left := Current_Left;

            if Current_Left then
               Event.Signal(Left_Pressed);
            else
               Event.Signal(Left_Released);
            end if;

         elsif Current_Right /= Previous_Right then

            Previous_Right := Current_Right;

            if Current_Right then
               Event.Signal(Right_Pressed);
            else
               Event.Signal(Right_Released);
            end if;

         end if;

         -- Poll approximately every 10 milliseconds.
         Next_Sample := Next_Sample + Milliseconds(10);
         delay until Next_Sample;

      end loop;

      -- Notify the motor task when simulation stops.
      Event.Signal(Shutdown);

      Put_Line ("Event Dispatcher stopped.");

   end EventDispatcherTask;


   --  TASK 2: MOTOR CONTROLLER

   task body MotorControlTask is

      type DriveMode is
        (Stopped,
         Forward,
         Backward,
         Turn_Left,
         Turn_Right);

      Received_Event : EventID;

      Current_Mode : DriveMode := Stopped;

      On_Black_Line : Boolean := False;

      procedure Stop_Motors is
      begin
         set_motor_speed(LeftMotor, 0);
         set_motor_speed(RightMotor, 0);
      end Stop_Motors;

   begin

      Put_Line ("Motor Control started.");

      loop

         -- Wait until the dispatcher sends an event.
         Event.Wait(Received_Event);

         case Received_Event is

            when Up_Pressed =>

               if not On_Black_Line then

                  Current_Mode := Forward;

                  set_motor_speed(LeftMotor, 250);
                  set_motor_speed(RightMotor, 250);

                  Put_Line ("Moving forward.");

               end if;


            when Up_Released =>

               if Current_Mode = Forward then
                  Current_Mode := Stopped;
                  Stop_Motors;
                  Put_Line ("Stopped.");
               end if;


            when Down_Pressed =>

               if not On_Black_Line then

                  Current_Mode := Backward;

                  set_motor_speed(LeftMotor, -250);
                  set_motor_speed(RightMotor, -250);

                  Put_Line ("Moving backward.");

               end if;


            when Down_Released =>

               if Current_Mode = Backward then
                  Current_Mode := Stopped;
                  Stop_Motors;
                  Put_Line ("Stopped.");
               end if;


            when Left_Pressed =>

               if not On_Black_Line then

                  Current_Mode := Turn_Left;

                  set_motor_speed(LeftMotor, -180);
                  set_motor_speed(RightMotor, 180);

                  Put_Line ("Turning left.");

               end if;


            when Left_Released =>

               if Current_Mode = Turn_Left then
                  Current_Mode := Stopped;
                  Stop_Motors;
                  Put_Line ("Stopped.");
               end if;


            when Right_Pressed =>

               if not On_Black_Line then

                  Current_Mode := Turn_Right;

                  set_motor_speed(LeftMotor, 180);
                  set_motor_speed(RightMotor, -180);

                  Put_Line ("Turning right.");

               end if;


            when Right_Released =>

               if Current_Mode = Turn_Right then
                  Current_Mode := Stopped;
                  Stop_Motors;
                  Put_Line ("Stopped.");
               end if;


            when Black_Line_Detected =>

               On_Black_Line := True;
               Current_Mode := Stopped;

               Stop_Motors;

               Put_Line ("BLACK LINE DETECTED!");
               Put_Line ("Robot stopped for safety.");


            when White_Line_Detected =>

               On_Black_Line := False;
               Current_Mode := Stopped;

               Stop_Motors;

               Put_Line ("White surface detected.");
               Put_Line ("Press a direction key to move again.");


            when Shutdown =>

               Stop_Motors;

               Put_Line ("Motor Control stopped.");

               exit;

         end case;

      end loop;

   end MotorControlTask;


   --  BACKGROUND PROCEDURE

   procedure Background is
   begin

      while not simulation_stopped loop
         delay 0.25;
      end loop;

   end Background;

end Tasks;
