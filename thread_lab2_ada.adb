with Ada.Numerics.Discrete_Random;
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Real_Time; use Ada.Real_Time;
procedure Thread_Lab2_Ada is

   dim : constant integer := 900000;
   thread_num : constant integer := 30;

   arr : array(1..dim) of integer;

   subtype Index_Range is Integer range 1 .. dim;
   package Index_Gen is new Ada.Numerics.Discrete_Random (Index_Range);
   Index_Generator: Index_Gen.Generator;

   procedure Fill_Array is
      neg_index : integer;
   begin
      for i in 1..dim loop
         arr(i) := i;
      end loop;
      Index_Gen.Reset (Index_Generator);
      neg_index := Index_Gen.Random (Index_Generator);
      arr(neg_index) := -arr(neg_index);
      Put_Line("Generated minimum in array: " & arr(neg_index)'img & " at index: " & neg_index'img);
   end Fill_Array;

   procedure part_min(start_index, finish_index : in integer; min_val : out integer; min_idx : out integer) is
   begin
      min_val := arr(start_index);
      min_idx := start_index;
      for i in start_index+1..finish_index loop
         if arr(i) < min_val then
            min_val := arr(i);
            min_idx := i;
         end if;
      end loop;
   end part_min;

   protected part_min_manager is
      procedure set_part_min(min : in Integer; min_idx : in Integer);
      entry get_min(min : out Integer; min_idx : out Integer); 
   private
      tasks_count : Integer := 0;
      min_temp : Integer := Integer'Last;
      min_idx_temp : Integer := -1;
   end part_min_manager;

   protected body part_min_manager is
      procedure set_part_min(min : in Integer; min_idx : in Integer) is
      begin
         if min < min_temp then
            min_temp := min;
            min_idx_temp := min_idx;
         end if;
         tasks_count := tasks_count + 1;
      end set_part_min;

      entry get_min(min : out Integer; min_idx : out Integer) when tasks_count = thread_num is
      begin
         min := min_temp;
         min_idx := min_idx_temp;
      end get_min;

   end part_min_manager;

   task type starter_thread is
      entry start(start_index_val, finish_index_val: in Integer);
   end starter_thread;

   task body starter_thread is
      min, min_idx : Integer;
      start_index, finish_index : Integer;
   begin
      accept start(start_index_val, finish_index_val : in Integer) do
         start_index := start_index_val;
         finish_index := finish_index_val;
      end start;

      part_min(start_index, finish_index, min, min_idx);
      part_min_manager.set_part_min(min, min_idx);
   end starter_thread;

   procedure parallel_min is
      min, min_idx : Integer;
      thread : array(1..thread_num) of starter_thread;
      elementsInThread : Integer := dim / thread_num;
      ostacha : Integer := dim mod thread_num;
      start_index_temp, finish_index_temp : Integer;
      start_time, end_time : Time;
      elapsed_time : Time_Span;
   begin
      start_time := Clock;

      start_index_temp := 1;
      for i in 1.. thread_num loop
         if i = 1 then
            finish_index_temp := start_index_temp + elementsInThread + ostacha - 1;
         else
            finish_index_temp := elementsInThread + start_index_temp - 1;
         end if;
         thread(i).start(start_index_temp, finish_index_temp);
         start_index_temp := finish_index_temp + 1;
      end loop;

      
      part_min_manager.get_min(min, min_idx);
      end_time := Clock;
      elapsed_time := end_time - start_time;
      Put_Line("Parallel search found minimum: " & min'img & " at index: " & min_idx'img & 
      ". Execution time: " & Duration'Image(To_Duration(elapsed_time) * 1000.0) & " ms");
   end parallel_min;

begin
   Fill_Array;
   parallel_min;
end Thread_Lab2_Ada;
